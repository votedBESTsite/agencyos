import { Injectable, NestMiddleware } from '@nestjs/common';
import { NextFunction, Request, Response } from 'express';
import { TenantContextService } from './tenant-context.service';
@Injectable() export class TenantContextMiddleware implements NestMiddleware { constructor(private readonly context:TenantContextService){} use(req:Request,_res:Response,next:NextFunction){const tenantId=(req as Request&{resolvedTenantId?:string}).resolvedTenantId;this.context.run(tenantId,req.header('x-request-id')??'unknown',next)} }
