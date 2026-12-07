import { Injectable } from '@nestjs/common';
import { PassportStrategy } from '@nestjs/passport';
import { ExtractJwt, Strategy } from 'passport-jwt';
@Injectable() export class RefreshStrategy extends PassportStrategy(Strategy,'jwt-refresh'){constructor(){super({jwtFromRequest:ExtractJwt.fromBodyField('refreshToken'),secretOrKey:process.env.JWT_SECRET??'local-development-secret-change-me'});}validate(payload:{sub:string;tenantId:string;sid:string;type:string}){if(payload.type!=='refresh')throw new Error('Invalid refresh token');return payload}}
