import { ApiBearerAuth, ApiOperation, ApiQuery, ApiTags } from '@nestjs/swagger';
import { Body, Delete, Get, Param, ParseUUIDPipe, Post, Put, Query, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { PermissionsGuard } from '../auth/guards/permissions.guard';
import { Permissions } from '../auth/decorators/permissions.decorator';
import { CurrentUser, AuthUser } from '../auth/decorators/current-user.decorator';
import { CrmCrudService, CrmListQuery } from './crm-crud.service';
import { CrmListQueryDto } from './dto/crm-list-query.dto';

export function crmController(service:CrmCrudService, resource:string, permission:string) {
  @ApiTags(`CRM ${resource}`) @ApiBearerAuth() @UseGuards(JwtAuthGuard,PermissionsGuard)
  class Controller {
    @Get() @Permissions(`${permission}.read`) @ApiOperation({summary:`List ${resource} with tenant-scoped filters and pagination`}) @ApiQuery({name:'filters',required:false,description:'JSON object of allowed filter values'})
    list(@CurrentUser() user:AuthUser,@Query() query:CrmListQueryDto){let filters:Record<string,string>|undefined;try{filters=query.filters?(typeof query.filters==='string'?JSON.parse(query.filters):query.filters):undefined}catch{filters=undefined}return service.list(user.tenantId,{...query,filters} as CrmListQuery)}
    @Get(':id') @Permissions(`${permission}.read`) @ApiOperation({summary:`Get ${resource} by ID`}) get(@CurrentUser()user:AuthUser,@Param('id')id:string){return service.get(user.tenantId,id)}
    @Post() @Permissions(`${permission}.create`) @ApiOperation({summary:`Create ${resource}`}) create(@CurrentUser()user:AuthUser,@Body()body:Record<string,unknown>){return service.create(user.tenantId,user.id,body)}
    @Put(':id') @Permissions(`${permission}.update`) @ApiOperation({summary:`Update ${resource}`}) update(@CurrentUser()user:AuthUser,@Param('id')id:string,@Body()body:Record<string,unknown>){return service.update(user.tenantId,user.id,id,body)}
    @Delete(':id') @Permissions(`${permission}.delete`) @ApiOperation({summary:`Delete ${resource}`}) remove(@CurrentUser()user:AuthUser,@Param('id')id:string){return service.remove(user.tenantId,user.id,id)}
  }
  Object.defineProperty(Controller,'name',{value:`${resource[0].toUpperCase()+resource.slice(1)}Controller`});
  return Controller;
}
