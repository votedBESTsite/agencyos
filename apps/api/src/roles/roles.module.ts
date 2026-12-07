import { Module } from '@nestjs/common';import { RolesController } from './roles.controller';import { RolesService } from './roles.service';import { JwtStrategy } from '../auth/strategies/jwt.strategy';
@Module({controllers:[RolesController],providers:[RolesService,JwtStrategy]})export class RolesModule{}
