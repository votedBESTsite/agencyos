import { BadRequestException, Injectable, NotFoundException, ServiceUnavailableException } from '@nestjs/common';
import { randomUUID } from 'crypto';
import { PrismaService } from '../database/prisma.service';

export type ProviderName = 'openai' | 'anthropic';
export interface ChatMessage { role:'system'|'user'|'assistant'; content:string }
export interface ChatResult { text:string; inputTokens:number; outputTokens:number; costUsd:number }
export interface AiProvider { complete(model:string,messages:ChatMessage[]):Promise<ChatResult> }

@Injectable()
export class OpenAiProvider implements AiProvider {
 async complete(model:string,messages:ChatMessage[]):Promise<ChatResult>{
  const key=process.env.OPENAI_API_KEY;if(!key)throw new ServiceUnavailableException('OpenAI provider is not configured');
  const response=await fetch('https://api.openai.com/v1/chat/completions',{method:'POST',headers:{Authorization:`Bearer ${key}`,'Content-Type':'application/json'},body:JSON.stringify({model,messages})});
  const body=await response.json() as {choices?:{message?:{content?:string}}[];usage?:{prompt_tokens?:number;completion_tokens?:number};error?:{message?:string}};
  if(!response.ok)throw new Error(body.error?.message??`OpenAI request failed (${response.status})`);
  const inputTokens=body.usage?.prompt_tokens??0,outputTokens=body.usage?.completion_tokens??0;
  return{text:body.choices?.[0]?.message?.content??'',inputTokens,outputTokens,costUsd:(inputTokens*0.0000025+outputTokens*0.00001)/1000};
 }
}
@Injectable()
export class AnthropicProvider implements AiProvider {
 async complete(model:string,messages:ChatMessage[]):Promise<ChatResult>{
  const key=process.env.ANTHROPIC_API_KEY;if(!key)throw new ServiceUnavailableException('Anthropic provider is not configured');
  const system=messages.filter(m=>m.role==='system').map(m=>m.content).join('\n');
  const response=await fetch('https://api.anthropic.com/v1/messages',{method:'POST',headers:{'x-api-key':key,'anthropic-version':'2023-06-01','content-type':'application/json'},body:JSON.stringify({model,max_tokens:2048,system,messages:messages.filter(m=>m.role!=='system').map(({role,content})=>({role,content}))})});
  const body=await response.json() as {content?:{text?:string}[];usage?:{input_tokens?:number;output_tokens?:number};error?:{message?:string}};
  if(!response.ok)throw new Error(body.error?.message??`Anthropic request failed (${response.status})`);
  const inputTokens=body.usage?.input_tokens??0,outputTokens=body.usage?.output_tokens??0;
  return{text:body.content?.map(c=>c.text??'').join('')??'',inputTokens,outputTokens,costUsd:(inputTokens*0.000003+outputTokens*0.000015)/1000};
 }
}

const BUILT_INS=[
 {name:'Discovery Agent',kind:'DISCOVERY',provider:'openai',model:'gpt-4o-mini',systemPrompt:'Analyze the request and produce a structured discovery summary with goals, constraints, assumptions, and open questions.'},
 {name:'Proposal Agent',kind:'PROPOSAL',provider:'openai',model:'gpt-4o-mini',systemPrompt:'Draft a clear, customer-oriented business proposal based only on the provided requirements. Identify assumptions.'},
 {name:'Documentation Agent',kind:'DOCUMENTATION',provider:'anthropic',model:'claude-3-5-haiku-latest',systemPrompt:'Produce accurate, concise technical documentation from supplied source material. Do not invent unsupported behavior.'},
 {name:'Support Agent',kind:'SUPPORT',provider:'anthropic',model:'claude-3-5-haiku-latest',systemPrompt:'Help resolve support questions using only the supplied context. Ask concise clarifying questions when required.'},
] as const;

@Injectable()
export class AiService {
 constructor(private readonly db:PrismaService,private readonly openai:OpenAiProvider,private readonly anthropic:AnthropicProvider){}
 async ensureAgents(tenantId:string){for(const a of BUILT_INS)await this.db.$executeRawUnsafe(`INSERT INTO "Agent"("id","tenantId","name","kind","provider","model","systemPrompt") VALUES($1,$2,$3,$4,$5,$6,$7) ON CONFLICT ("tenantId","name") DO NOTHING`,randomUUID(),tenantId,a.name,a.kind,a.provider,a.model);return this.agents(tenantId)}
 async agents(tenantId:string){return this.db.$queryRawUnsafe(`SELECT "id","name","kind","provider","model","enabled","createdAt" FROM "Agent" WHERE "tenantId"=$1 ORDER BY "name"`,tenantId)}
 async createConversation(tenantId:string,userId:string,agentId:string,title:string){const id=randomUUID();const rows=await this.db.$queryRawUnsafe<any[]>(`INSERT INTO "Conversation"("id","tenantId","userId","agentId","title") VALUES($1,$2,$3,$4,$5) RETURNING *`,id,tenantId,userId,agentId,title);return rows[0]}
 async conversations(tenantId:string,userId:string){return this.db.$queryRawUnsafe(`SELECT * FROM "Conversation" WHERE "tenantId"=$1 AND "userId"=$2 ORDER BY "updatedAt" DESC`,tenantId,userId)}
 async runs(tenantId:string,userId:string){return this.db.$queryRawUnsafe(`SELECT * FROM "AgentRun" WHERE "tenantId"=$1 AND "userId"=$2 ORDER BY "createdAt" DESC LIMIT 100`,tenantId,userId)}
 async metrics(tenantId:string){const r=await this.db.$queryRawUnsafe<any[]>(`SELECT count(*)::int AS requests,count(*) FILTER(WHERE "status"='SUCCEEDED')::int AS succeeded,COALESCE(sum("costUsd"),0)::float AS costs,COALESCE(avg("latencyMs"),0)::float AS latency FROM "AgentRun" WHERE "tenantId"=$1`,tenantId);const x=r[0];return{requests:x.requests,costs:Number(x.costs),successRate:x.requests?x.succeeded/x.requests:0,latencyMs:Number(x.latency)}}
 async run(tenantId:string,userId:string,input:{agentId:string;prompt:string;conversationId?:string}){
  const agents=await this.db.$queryRawUnsafe<any[]>(`SELECT * FROM "Agent" WHERE "tenantId"=$1 AND "id"=$2 AND "enabled"=true`,tenantId,input.agentId);const agent=agents[0];if(!agent)throw new NotFoundException('Agent not found or disabled');
  let conversationId=input.conversationId;if(conversationId){const c=await this.db.$queryRawUnsafe<any[]>(`SELECT "id" FROM "Conversation" WHERE "tenantId"=$1 AND "userId"=$2 AND "id"=$3`,tenantId,userId,conversationId);if(!c.length)throw new NotFoundException('Conversation not found')}else{const c=await this.createConversation(tenantId,userId,agent.id,input.prompt.slice(0,80));conversationId=c.id}
  const memories=await this.db.$queryRawUnsafe<any[]>(`SELECT "key","value" FROM "AgentMemory" WHERE "tenantId"=$1 AND "agentId"=$2 AND ("userId"=$3 OR "userId" IS NULL) ORDER BY "updatedAt" DESC LIMIT 20`,tenantId,agent.id,userId);
  const history=await this.db.$queryRawUnsafe<any[]>(`SELECT "role","content" FROM "ConversationMessage" WHERE "tenantId"=$1 AND "conversationId"=$2 ORDER BY "createdAt" DESC LIMIT 20`,tenantId,conversationId);
  const memoryContext=memories.length?`\nRelevant memory:\n${memories.map(m=>`${m.key}: ${m.value}`).join('\n')}`:'';
  const messages:ChatMessage[]=[{role:'system',content:agent.systemPrompt+memoryContext},...history.reverse().map(m=>({role:m.role,content:m.content}) as ChatMessage),{role:'user',content:input.prompt}];
  const runId=randomUUID(),started=Date.now();await this.db.$executeRawUnsafe(`INSERT INTO "AgentRun"("id","tenantId","agentId","conversationId","userId","input","provider","model") VALUES($1,$2,$3,$4,$5,$6,$7,$8)`,runId,tenantId,agent.id,conversationId,userId,input.prompt,agent.provider,agent.model);
  try{const provider:AiProvider=agent.provider==='openai'?this.openai:this.anthropic;const result=await provider.complete(agent.model,messages);const latency=Date.now()-started;
   await this.db.$executeRawUnsafe(`INSERT INTO "ConversationMessage"("id","tenantId","conversationId","role","content") VALUES($1,$2,$3,'user',$4),($5,$2,$3,'assistant',$6)`,randomUUID(),tenantId,conversationId,input.prompt,randomUUID(),result.text);
   await this.db.$executeRawUnsafe(`UPDATE "AgentRun" SET "status"='SUCCEEDED',"output"=$3,"inputTokens"=$4,"outputTokens"=$5,"costUsd"=$6,"latencyMs"=$7,"completedAt"=now() WHERE "tenantId"=$1 AND "id"=$2`,tenantId,runId,result.text,result.inputTokens,result.outputTokens,result.costUsd,latency);
   await this.db.$executeRawUnsafe(`UPDATE "Conversation" SET "updatedAt"=now() WHERE "tenantId"=$1 AND "id"=$2`,tenantId,conversationId);
   return{runId,conversationId,...result,latencyMs:latency};
  }catch(error){await this.db.$executeRawUnsafe(`UPDATE "AgentRun" SET "status"='FAILED',"error"=$3,"latencyMs"=$4,"completedAt"=now() WHERE "tenantId"=$1 AND "id"=$2`,tenantId,runId,error instanceof Error?error.message:'Provider error',Date.now()-started);throw error}
 }
 async upsertMemory(tenantId:string,agentId:string,userId:string|undefined,key:string,value:string){const exists=await this.db.$queryRawUnsafe<any[]>(`SELECT "id" FROM "Agent" WHERE "tenantId"=$1 AND "id"=$2`,tenantId,agentId);if(!exists.length)throw new NotFoundException('Agent not found');return this.db.$executeRawUnsafe(`INSERT INTO "AgentMemory"("id","tenantId","agentId","userId","key","value") VALUES($1,$2,$3,$4,$5,$6) ON CONFLICT ("tenantId","agentId","userId","key") DO UPDATE SET "value"=EXCLUDED."value","updatedAt"=now()`,randomUUID(),tenantId,agentId,userId??null,key,value)}
 async memory(tenantId:string,agentId:string,userId:string){return this.db.$queryRawUnsafe(`SELECT "id","agentId","userId","key","value","updatedAt" FROM "AgentMemory" WHERE "tenantId"=$1 AND "agentId"=$2 AND ("userId"=$3 OR "userId" IS NULL) ORDER BY "updatedAt" DESC`,tenantId,agentId,userId)}
}
