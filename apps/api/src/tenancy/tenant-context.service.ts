import { Injectable } from '@nestjs/common';
import { AsyncLocalStorage } from 'async_hooks';
interface TenantRequestContext { tenantId?: string; requestId: string }
@Injectable() export class TenantContextService { private readonly storage=new AsyncLocalStorage<TenantRequestContext>(); run(tenantId:string|undefined,requestId:string,callback:()=>void){this.storage.run({tenantId,requestId},callback)} get tenantId(){return this.storage.getStore()?.tenantId} requireTenantId(){const id=this.tenantId;if(!id)throw new Error('Tenant context is required');return id} get requestId(){return this.storage.getStore()?.requestId} }
