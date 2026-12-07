import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { randomUUID } from 'crypto';
import { PrismaService } from '../database/prisma.service';

export type TicketStatus = 'OPEN'|'PENDING'|'RESOLVED'|'CLOSED';
export type TicketType = 'TECHNICAL'|'BILLING'|'FEATURE_REQUEST'|'BUG'|'EMERGENCY';
const SLA: Record<TicketType,{response:number;resolution:number}> = {
  TECHNICAL:{response:60,resolution:1440}, BILLING:{response:120,resolution:2880},
  FEATURE_REQUEST:{response:480,resolution:10080}, BUG:{response:30,resolution:720}, EMERGENCY:{response:5,resolution:120},
};
@Injectable()
export class SupportService {
  constructor(private readonly db:PrismaService){}
  async listTickets(tenantId:string,query:{status?:string;type?:string;search?:string;page?:number;limit?:number;assigneeId?:string}){
    const page=Math.max(1,Number(query.page)||1),limit=Math.min(100,Math.max(1,Number(query.limit)||25));
    const values:unknown[]=[tenantId];let where='"tenantId"=$1';
    if(query.status){values.push(query.status.toUpperCase());where+=` AND "status"=$${values.length}`}
    if(query.type){values.push(query.type.toUpperCase());where+=` AND "type"=$${values.length}`}
    if(query.assigneeId){values.push(query.assigneeId);where+=` AND "assigneeId"=$${values.length}`}
    if(query.search){values.push(`%${query.search}%`);where+=` AND ("subject" ILIKE $${values.length} OR "description" ILIKE $${values.length})`}
    const count=await this.db.$queryRawUnsafe<Array<{count:bigint}>>(`SELECT count(*)::bigint AS count FROM "Ticket" WHERE ${where}`,...values);
    const rows=await this.db.$queryRawUnsafe(`SELECT * FROM "Ticket" WHERE ${where} ORDER BY "createdAt" DESC LIMIT ${limit} OFFSET ${(page-1)*limit}`,...values);
    const total=Number(count[0]?.count??0);return{data:rows,pagination:{page,limit,total,totalPages:Math.ceil(total/limit)}};
  }
  async getTicket(tenantId:string,id:string){const rows=await this.db.$queryRawUnsafe<any[]>(`SELECT * FROM "Ticket" WHERE "tenantId"=$1 AND "id"=$2`,tenantId,id);if(!rows.length)throw new NotFoundException('Ticket not found');return rows[0]}
  async createTicket(tenantId:string,userId:string,input:{subject:string;description:string;type:TicketType;priority?:string}){
    const now=new Date(),sla=SLA[input.type];if(!sla)throw new BadRequestException('Unsupported ticket type');const id=randomUUID();
    const rows=await this.db.$queryRawUnsafe<any[]>(`INSERT INTO "Ticket"("id","tenantId","requesterId","subject","description","type","priority","responseDueAt","resolutionDueAt","createdAt","updatedAt") VALUES($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$10) RETURNING *`,id,tenantId,userId,input.subject,input.description,input.type,input.priority??(input.type==='EMERGENCY'?'URGENT':'NORMAL'),new Date(now.getTime()+sla.response*60000),new Date(now.getTime()+sla.resolution*60000),now);
    await this.audit(tenantId,userId,'create','ticket',id);return rows[0];
  }
  async updateTicket(tenantId:string,actorId:string,id:string,input:{status?:TicketStatus;assigneeId?:string|null;priority?:string;csatScore?:number}){
    await this.getTicket(tenantId,id);if(input.assigneeId){const users=await this.db.$queryRawUnsafe<any[]>(`SELECT "id" FROM "User" WHERE "id"=$1 AND "tenantId"=$2 AND "isActive"=true`,input.assigneeId,tenantId);if(!users.length)throw new BadRequestException('Assignee must be an active user in this tenant')}
    if(input.status&&!['OPEN','PENDING','RESOLVED','CLOSED'].includes(input.status))throw new BadRequestException('Invalid status');
    if(input.csatScore!==undefined&&(input.csatScore<1||input.csatScore>5))throw new BadRequestException('CSAT must be from 1 to 5');
    const rows=await this.db.$queryRawUnsafe<any[]>(`UPDATE "Ticket" SET "status"=COALESCE($3,"status"),"assigneeId"=CASE WHEN $4::boolean THEN $5 ELSE "assigneeId" END,"priority"=COALESCE($6,"priority"),"csatScore"=COALESCE($7,"csatScore"),"resolvedAt"=CASE WHEN $3 IN ('RESOLVED','CLOSED') THEN COALESCE("resolvedAt",now()) WHEN $3='OPEN' THEN NULL ELSE "resolvedAt" END,"updatedAt"=now() WHERE "tenantId"=$1 AND "id"=$2 RETURNING *`,tenantId,id,input.status??null,input.assigneeId!==undefined,input.assigneeId??null,input.priority??null,input.csatScore??null);
    await this.audit(tenantId,actorId,'update','ticket',id);return rows[0];
  }
  async comment(tenantId:string,authorId:string,ticketId:string,body:string,isInternal=false){if(!body.trim())throw new BadRequestException('Comment cannot be empty');await this.getTicket(tenantId,ticketId);const id=randomUUID();const rows=await this.db.$queryRawUnsafe<any[]>(`INSERT INTO "TicketComment"("id","tenantId","ticketId","authorId","body","isInternal") VALUES($1,$2,$3,$4,$5,$6) RETURNING *`,id,tenantId,ticketId,authorId,body,isInternal);await this.db.$executeRawUnsafe(`UPDATE "Ticket" SET "firstRespondedAt"=COALESCE("firstRespondedAt",now()),"updatedAt"=now() WHERE "tenantId"=$1 AND "id"=$2 AND "requesterId"<>$3`,tenantId,ticketId,authorId);await this.audit(tenantId,authorId,'comment','ticket',ticketId);return rows[0]}
  async comments(tenantId:string,ticketId:string){await this.getTicket(tenantId,ticketId);return this.db.$queryRawUnsafe(`SELECT * FROM "TicketComment" WHERE "tenantId"=$1 AND "ticketId"=$2 AND "isInternal"=false ORDER BY "createdAt" ASC`,tenantId,ticketId)}
  async escalate(tenantId:string,actorId:string,id:string){const rows=await this.db.$queryRawUnsafe<any[]>(`UPDATE "Ticket" SET "escalationLevel"="escalationLevel"+1,"priority"='URGENT',"updatedAt"=now() WHERE "tenantId"=$1 AND "id"=$2 RETURNING *`,tenantId,id);if(!rows.length)throw new NotFoundException('Ticket not found');await this.audit(tenantId,actorId,'escalate','ticket',id);return rows[0]}
  async dashboard(tenantId:string){const rows=await this.db.$queryRawUnsafe<any[]>(`SELECT count(*) FILTER(WHERE "status" IN ('OPEN','PENDING'))::int AS "openTickets",avg(EXTRACT(EPOCH FROM("firstRespondedAt"-"createdAt"))/60) AS "averageResponseMinutes",avg(EXTRACT(EPOCH FROM("resolvedAt"-"createdAt"))/60) FILTER(WHERE "resolvedAt" IS NOT NULL) AS "averageResolutionMinutes",avg("csatScore") FILTER(WHERE "csatScore" IS NOT NULL) AS "csatScore" FROM "Ticket" WHERE "tenantId"=$1`,tenantId);const x=rows[0];return{openTickets:x.openTickets,averageResponseMinutes:Number(x.averageResponseMinutes??0),averageResolutionMinutes:Number(x.averageResolutionMinutes??0),csatScore:Number(x.csatScore??0)}}
  async listArticles(tenantId:string,search?:string){if(search)return this.db.$queryRawUnsafe(`SELECT "id","title","slug","content","category","updatedAt" FROM "KnowledgeArticle" WHERE "tenantId"=$1 AND "published"=true AND ("title" ILIKE $2 OR "content" ILIKE $2) ORDER BY "updatedAt" DESC`,tenantId,`%${search}%`);return this.db.$queryRawUnsafe(`SELECT "id","title","slug","content","category","updatedAt" FROM "KnowledgeArticle" WHERE "tenantId"=$1 AND "published"=true ORDER BY "updatedAt" DESC`,tenantId)}
  async createArticle(tenantId:string,authorId:string,input:{title:string;slug:string;content:string;category?:string;published?:boolean}){const rows=await this.db.$queryRawUnsafe<any[]>(`INSERT INTO "KnowledgeArticle"("id","tenantId","authorId","title","slug","content","category","published","updatedAt") VALUES($1,$2,$3,$4,$5,$6,$7,$8,now()) RETURNING *`,randomUUID(),tenantId,authorId,input.title,input.slug,input.content,input.category??null,input.published??false);return rows[0]}
  private audit(tenantId:string,actorId:string,action:string,entity:string,id:string){return this.db.$executeRawUnsafe(`INSERT INTO "AuditLog"("id","tenantId","actorId","action","entity","entityId") VALUES($1,$2,$3,$4,$5,$6)`,randomUUID(),tenantId,actorId,action,entity,id)}
}
