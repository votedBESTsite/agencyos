import { Injectable, CanActivate, ExecutionContext } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { ROLES_KEY } from '../decorators/roles.decorator';
@Injectable() export class RolesGuard implements CanActivate { constructor(private readonly reflector:Reflector){} canActivate(ctx:ExecutionContext){const required=this.reflector.getAllAndOverride<string[]>(ROLES_KEY,[ctx.getHandler(),ctx.getClass()]);if(!required?.length)return true;const user=ctx.switchToHttp().getRequest().user as {roles?:string[]}|undefined;return !!user&&required.every(role=>user.roles?.includes(role))} }
