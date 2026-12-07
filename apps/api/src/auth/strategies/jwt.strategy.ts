import { Injectable } from '@nestjs/common';
import { PassportStrategy } from '@nestjs/passport';
import { ExtractJwt, Strategy } from 'passport-jwt';
import { PrismaService } from '../../database/prisma.service';
import { AuthUser } from '../decorators/current-user.decorator';
@Injectable() export class JwtStrategy extends PassportStrategy(Strategy,'jwt') { constructor(private readonly prisma:PrismaService){super({jwtFromRequest:ExtractJwt.fromAuthHeaderAsBearerToken(),secretOrKey:process.env.JWT_SECRET??'local-development-secret-change-me'});} async validate(payload:{sub:string;tenantId:string;sid:string}):Promise<AuthUser>{const user=await this.prisma.user.findFirst({where:{id:payload.sub,tenantId:payload.tenantId,isActive:true,sessions:{some:{id:payload.sid,revokedAt:null,expiresAt:{gt:new Date()}}}},include:{roles:{include:{role:{include:{permissions:{include:{permission:true}}}}}}}});if(!user)throw new Error('Invalid session');return{id:user.id,tenantId:user.tenantId,email:user.email,sessionId:payload.sid,roles:user.roles.map(x=>x.role.name),permissions:[...new Set(user.roles.flatMap(x=>x.role.permissions.map(p=>p.permission.key)))]}} }
