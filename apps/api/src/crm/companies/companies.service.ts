import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../database/prisma.service';
import { CrmCrudService } from '../crm-crud.service';
import { companiesConfig } from './companies.config';
@Injectable() export class CompaniesService extends CrmCrudService { constructor(db:PrismaService){super(db,companiesConfig)} }
