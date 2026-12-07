import { Body, Controller, Post, Req, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Request } from 'express';
import { AuthService } from './auth.service';
import { RegisterDto } from './dto/register.dto';import{LoginDto}from'./dto/login.dto';import{RefreshDto}from'./dto/refresh.dto';import{ForgotPasswordDto}from'./dto/forgot-password.dto';import{ResetPasswordDto}from'./dto/reset-password.dto';import{VerifyEmailDto}from'./dto/verify-email.dto';import{JwtAuthGuard}from'./guards/jwt-auth.guard';import{CurrentUser,AuthUser}from'./decorators/current-user.decorator';
@ApiTags('auth')@Controller('auth')export class AuthController{constructor(private readonly auth:AuthService){}
@Post('register')@ApiOperation({summary:'Create workspace and register its initial user'})register(@Body()dto:RegisterDto){return this.auth.register(dto)}
@Post('login')@ApiOperation({summary:'Authenticate with tenant header x-tenant-id'})login(@Body()dto:LoginDto,@Req()req:Request){return this.auth.login(dto,(req as Request&{resolvedTenantId?:string}).resolvedTenantId)}
@Post('refresh')refresh(@Body()dto:RefreshDto){return this.auth.refresh(dto.refreshToken)}
@Post('forgot-password')forgot(@Body()dto:ForgotPasswordDto){return this.auth.forgotPassword(dto.email)}
@Post('reset-password')reset(@Body()dto:ResetPasswordDto){return this.auth.resetPassword(dto.token,dto.password)}
@Post('verify-email')verify(@Body()dto:VerifyEmailDto){return this.auth.verifyEmail(dto.token)}
@Post('logout')@UseGuards(JwtAuthGuard)@ApiBearerAuth()logout(@CurrentUser()user:AuthUser){return this.auth.logout(user.id,user.tenantId,user.sessionId)}}
