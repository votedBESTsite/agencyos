import { Module } from '@nestjs/common';import { UsersController } from './users.controller';import { UsersService } from './users.service';import { JwtStrategy } from '../auth/strategies/jwt.strategy';import { PermissionsGuard } from '../auth/guards/permissions.guard';
@Module({controllers:[UsersController],providers:[UsersService,JwtStrategy,PermissionsGuard]})export class UsersModule{}
