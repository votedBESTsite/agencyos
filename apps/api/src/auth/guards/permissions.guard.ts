import { Injectable, CanActivate, ExecutionContext } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { PERMISSIONS_KEY } from '../decorators/permissions.decorator';
@Injectable() export class PermissionsGuard implements CanActivate { constructor(private readonly reflector:Reflector){} canActivate(ctx:ExecutionContext){const required=this.reflector.getAllAndOverride<string[]>(PERMISSIONS_KEY,[ctx.getHandler(),ctx.getClass()]);if(!required?.length)return true;const user=ctx.switchToHttp().getRequest().user as {permissions?:string[]}|undefined;return !!user&&required.every(permission=>user.permissions?.includes(permission))} }
