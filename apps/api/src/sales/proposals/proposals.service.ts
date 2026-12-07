import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../database/prisma.service';
import { CreateProposalDto } from './dto/create-proposal.dto';
const transitions: Record<string,string[]> = { DRAFT:['SENT'], SENT:['VIEWED','ACCEPTED','REJECTED'], VIEWED:['ACCEPTED','REJECTED'], ACCEPTED:[], REJECTED:[] };
@Injectable()
export class ProposalsService {
  constructor(private readonly db:PrismaService){}
  list(tenantId:string,status?:string){return this.db.proposal.findMany({where:{tenantId,...(status?{status:status.toUpperCase()}:{})},orderBy:{createdAt:'desc'}})}
  async create(tenantId:string,userId:string,dto:CreateProposalDto){for(const [field,model] of [['companyId','company'],['contactId','contact']] as const){const id=dto[field];if(id&&!await (this.db as any)[model].findFirst({where:{id,tenantId},select:{id:true}}))throw new BadRequestException(`${model} not found in tenant`)}return this.db.proposal.create({data:{tenantId,createdById:userId,...dto,amount:dto.amount===undefined?undefined:dto.amount}})}
  async transition(tenantId:string,id:string,status:string){const proposal=await this.db.proposal.findFirst({where:{id,tenantId}});if(!proposal)throw new NotFoundException('Proposal not found');const next=status.toUpperCase();if(!transitions[proposal.status]?.includes(next))throw new BadRequestException(`Cannot transition proposal from ${proposal.status} to ${next}`);const now=new Date();return this.db.proposal.update({where:{id},data:{status:next,...(next==='SENT'?{sentAt:now}:{}),...(next==='VIEWED'?{viewedAt:now}:{}),...(['ACCEPTED','REJECTED'].includes(next)?{decidedAt:now}:{})}})}
}
