import { IsIn, IsInt, IsOptional, IsString, Max, Min } from 'class-validator';
import { Type } from 'class-transformer';
import { ApiPropertyOptional } from '@nestjs/swagger';
export class CrmListQueryDto {
 @ApiPropertyOptional() @IsOptional() @IsString() search?:string;
 @ApiPropertyOptional({default:1}) @IsOptional() @Type(()=>Number) @IsInt() @Min(1) page=1;
 @ApiPropertyOptional({default:25,maximum:100}) @IsOptional() @Type(()=>Number) @IsInt() @Min(1) @Max(100) limit=25;
 @ApiPropertyOptional() @IsOptional() @IsString() sort?:string;
 @ApiPropertyOptional({enum:['asc','desc']}) @IsOptional() @IsIn(['asc','desc']) order?:'asc'|'desc';
 @ApiPropertyOptional({type:'object',additionalProperties:{type:'string'}}) @IsOptional() filters?:Record<string,string>;
}
