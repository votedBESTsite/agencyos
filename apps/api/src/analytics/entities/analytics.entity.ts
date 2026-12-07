export interface AnalyticsEventModel { id:string;tenantId:string;eventType:string;entityType:string|null;entityId:string|null;userId:string|null;metadata:Record<string,unknown>;occurredAt:Date;deletedAt:Date|null }
export interface DashboardModel { id:string;tenantId:string;ownerId:string|null;name:string;visibility:'PERSONAL'|'TEAM'|'COMPANY';layout:unknown[];isDefault:boolean }
export interface ReportModel { id:string;tenantId:string;ownerId:string|null;name:string;kind:string;definition:Record<string,unknown>;deletedAt:Date|null }
export interface KpiValueModel { id:string;tenantId:string;definitionId:string;value:number;periodStart:Date;periodEnd:Date }
