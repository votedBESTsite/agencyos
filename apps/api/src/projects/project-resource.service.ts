import { Injectable, BadRequestException, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../database/prisma.service';
export interface ProjectQuery { search?:string; page?:number; limit?:number; sort?:string; order?:'asc'|'desc'; status?:string; projectId?:string; assignedToId?:string; from?:string; to?:string }
export interface ProjectResourceConfig { model:string; entity:string; writable:string[]; searchable:string[]; filterable:string[]; sortable:string[]; relationChecks?:Record<string,string> }
const dateFields=new Set(['startDate','dueDate','endDate','entryDate','completedAt']);
@Injectable()
export class ProjectResourceService {
  constructor(protected readonly db:PrismaService, private readonly cfg:ProjectResourceConfig){}
  private delegate():any{return (this.db as any)[this.cfg.model]}
  private where(tenantId:string,q:ProjectQuery={}){const w:Record<string,any>={tenantId};if(q.search?.trim())w.OR=this.cfg.searchable.map(f=>({[f]:{contains:q.search!.trim(),mode:'insensitive'}}));for(const key of this.cfg.filterable){const v=(q as any)[key];if(v!==undefined&&v!=='')w[key]=v}if(q.from||q.to){const dateKey=this.cfg.filterable.includes('entryDate')?'entryDate':this.cfg.filterable.includes('dueDate')?'dueDate':undefined;if(dateKey)w[dateKey]={...(q.from?{gte:new Date(q.from)}:{}),...(q.to?{lte:new Date(q.to)}:{})}}return w}
  async list(tenantId:string,q:ProjectQuery={}){const page=Math.max(1,Number(q.page)||1),limit=Math.min(100,Math.max(1,Number(q.limit)||25)),sort=this.cfg.sortable.includes(q.sort??'')?q.sort!:'createdAt',where=this.where(tenantId,q);const [data,total]=await Promise.all([this.delegate().findMany({where,skip:(page-1)*limit,take:limit,orderBy:{[sort]:q.order==='asc'?'asc':'desc'}}),this.delegate().count({where})]);return{data,pagination:{page,limit,total,totalPages:Math.ceil(total/limit)}}}
  async get(tenantId:string,id:string){const result=await this.delegate().findFirst({where:{id,tenantId}});if(!result)throw new NotFoundException(`${this.cfg.entity} not found`);return result}
  private async checkRelations(tenantId:string,input:Record<string,unknown>){for(const [field,model] of Object.entries(this.cfg.relationChecks??{})){const id=input[field];if(typeof id==='string'&&id){const found=await (this.db as any)[model].findFirst({where:{id,tenantId},select:{id:true}});if(!found)throw new BadRequestException(`Invalid ${field} for tenant`)}}}
  private clean(input:Record<string,unknown>){const data:Record<string,unknown>={};for(const key of this.cfg.writable)if(input[key]!==undefined)data[key]=dateFields.has(key)&&input[key]!==null?new Date(String(input[key])):input[key];return data}
  private audit(tenantId:string,actorId:string,action:string,id:string){return this.db.auditLog.create({data:{tenantId,actorId,action,entity:this.cfg.entity,entityId:id}})}
  async create(tenantId:string,actorId:string,input:Record<string,unknown>){const data={tenantId,...this.clean(input)};await this.checkRelations(tenantId,data);const row=await this.delegate().create({data});await this.audit(tenantId,actorId,'create',row.id);return row}
  async update(tenantId:string,actorId:string,id:string,input:Record<string,unknown>){const existing=await this.get(tenantId,id),data=this.clean(input);await this.checkRelations(tenantId,data);const updated=await this.delegate().update({where:{id:existing.id},data});await this.audit(tenantId,actorId,'update',id);return updated}
  async remove(tenantId:string,actorId:string,id:string){const existing=await this.get(tenantId,id);await this.delegate().delete({where:{id:existing.id}});await this.audit(tenantId,actorId,'delete',id);return{success:true}}
}
