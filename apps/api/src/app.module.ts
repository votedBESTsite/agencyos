import { Module, MiddlewareConsumer, NestModule, RequestMethod } from '@nestjs/common';
import { DatabaseModule } from './database/database.module';
import { AuthModule } from './auth/auth.module';import { UsersModule } from './users/users.module';import { RolesModule } from './roles/roles.module';import { PermissionsModule } from './permissions/permissions.module';import { TenantsModule } from './tenants/tenants.module';
import { TenantResolver } from './tenancy/tenant-resolver.middleware';import { TenantContextMiddleware } from './tenancy/tenant-context.middleware';import { CrmModule } from './crm/crm.module';
@Module({imports:[DatabaseModule,AuthModule,UsersModule,RolesModule,PermissionsModule,TenantsModule,CrmModule]})export class AppModule implements NestModule{configure(consumer:MiddlewareConsumer){consumer.apply(TenantResolver,TenantContextMiddleware).forRoutes({path:'*',method:RequestMethod.ALL})}}
