import { Injectable, NestMiddleware } from '@nestjs/common';
import { randomUUID } from 'crypto';
import { NextFunction, Request, Response } from 'express';
import { TenantContextService } from './tenant-context.service';
@Injectable() export class TenantMiddleware implements NestMiddleware { constructor(private readonly context:TenantContextService){} use(req:Request,_res:Response,next:NextFunction){const tenantId=(req as Request&{resolvedTenantId?:string}).resolvedTenantId;this.context.run(tenantId,randomUUID(),next)} }
