import { Injectable, NestMiddleware, NotFoundException } from '@nestjs/common';
import { NextFunction, Request, Response } from 'express';
import { PrismaService } from '../database/prisma.service';
@Injectable() export class TenantResolver implements NestMiddleware { constructor(private readonly prisma:PrismaService){} async use(req:Request,_res:Response,next:NextFunction){try{const hint=req.header(process.env.TENANT_HEADER??'x-tenant-id');if(!hint)return next();const tenant=await this.prisma.tenant.findFirst({where:{OR:[{id:hint},{slug:hint}]},select:{id:true}});if(!tenant)throw new NotFoundException('Tenant not found');(req as Request&{resolvedTenantId?:string}).resolvedTenantId=tenant.id;next()}catch(error){next(error)}} }
