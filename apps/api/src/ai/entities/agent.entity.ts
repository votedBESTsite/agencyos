export interface AgentEntity{id:string;tenantId:string;name:string;kind:'DISCOVERY'|'PROPOSAL'|'DOCUMENTATION'|'SUPPORT';provider:'openai'|'anthropic';model:string;enabled:boolean}
