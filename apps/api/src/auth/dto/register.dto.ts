import { IsEmail, IsOptional, IsString, MinLength, MaxLength } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
export class RegisterDto{@ApiProperty()@IsEmail()email!:string;@ApiProperty({minLength:12})@IsString()@MinLength(12)@MaxLength(128)password!:string;@ApiProperty()@IsString()@MaxLength(80)firstName!:string;@ApiProperty()@IsString()@MaxLength(80)lastName!:string;@ApiPropertyOptional()@IsOptional()@IsString()@MaxLength(100)tenantName?:string}
