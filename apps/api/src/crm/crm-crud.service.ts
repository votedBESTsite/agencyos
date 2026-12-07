import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../database/prisma.service';

export interface CrmConfig {
  model: string;
  entity: string;
  permission: string;
  searchable: string[];
  filterable: string[];
  sortable: string[];
  writable: string[];
}
export interface CrmListQuery { search?: string; page?: number; limit?: number; sort?: string; order?: 'asc'|'desc'; filters?: Record<string,string> }
@Injectable()
export class CrmCrudService {
  constructor(protected readonly prisma: PrismaService, private readonly config: CrmConfig) {}
  private delegate(): any { return (this.prisma as any)[this.config.model]; }
  private scopedWhere(tenantId: string, query: CrmListQuery = {}) {
    const where: Record<string, unknown> = { tenantId };
    if (query.search?.trim()) where.OR = this.config.searchable.map((field) => ({ [field]: { contains: query.search!.trim(), mode: 'insensitive' } }));
    for (const [key,value] of Object.entries(query.filters ?? {})) {
      if (this.config.filterable.includes(key) && value !== '') where[key] = value;
    }
    return where;
  }
  async list(tenantId: string, query: CrmListQuery = {}) {
    const page = Math.max(1, Number(query.page) || 1);
    const limit = Math.min(100, Math.max(1, Number(query.limit) || 25));
    const sort = this.config.sortable.includes(query.sort ?? '') ? query.sort! : 'createdAt';
    const where = this.scopedWhere(tenantId, query);
    const [data,total] = await Promise.all([
      this.delegate().findMany({ where, skip:(page-1)*limit, take:limit, orderBy:{[sort]:query.order === 'asc'?'asc':'desc'} }),
      this.delegate().count({ where }),
    ]);
    return { data, pagination:{page,limit,total,totalPages:Math.ceil(total/limit)} };
  }
  async get(tenantId: string, id: string) {
    const record = await this.delegate().findFirst({ where:{id,tenantId} });
    if (!record) throw new NotFoundException(`${this.config.entity} not found`);
    return record;
  }
  private async audit(tenantId:string, actorId:string, action:string, id:string, metadata?:Record<string,unknown>) {
    await this.prisma.auditLog.create({data:{tenantId,actorId,action,entity:this.config.entity,entityId:id,metadata:metadata as any}});
  }
  async create(tenantId:string, actorId:string, input:Record<string,unknown>) {
    const data:Record<string,unknown>={tenantId};
    for(const key of this.config.writable) if(input[key] !== undefined) data[key]=input[key];
    for(const relationId of ['companyId','contactId','leadId','opportunityId']) {
      const id=data[relationId];
      if(typeof id==='string' && id) {
        const model=relationId.replace('Id','');
        const exists=await (this.prisma as any)[model].findFirst({where:{id,tenantId},select:{id:true}});
        if(!exists) throw new BadRequestException(`Invalid ${relationId} for tenant`);
      }
    }
    const record=await this.delegate().create({data});
    await this.audit(tenantId,actorId,'create',record.id);
    return record;
  }
  async update(tenantId:string, actorId:string, id:string, input:Record<string,unknown>) {
    const existing=await this.get(tenantId,id);
    const data:Record<string,unknown>={};
    for(const key of this.config.writable) if(input[key] !== undefined) data[key]=input[key];
    for(const relationId of ['companyId','contactId','leadId','opportunityId']) {
      const relation=data[relationId];
      if(typeof relation==='string' && relation) {
        const model=relationId.replace('Id','');
        const exists=await (this.prisma as any)[model].findFirst({where:{id:relation,tenantId},select:{id:true}});
        if(!exists) throw new BadRequestException(`Invalid ${relationId} for tenant`);
      }
    }
    const updated=await this.delegate().update({where:{id:existing.id},data});
    await this.audit(tenantId,actorId,'update',id,{fields:Object.keys(data)});
    return updated;
  }
  async remove(tenantId:string, actorId:string, id:string) {
    const existing=await this.get(tenantId,id);
    await this.delegate().delete({where:{id:existing.id}});
    await this.audit(tenantId,actorId,'delete',id);
    return {success:true};
  }
}
