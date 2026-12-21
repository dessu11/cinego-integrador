import {
  Body,
  Controller,
  Get,
  Param,
  ParseIntPipe,
  Post,
  Req,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';
import { CreateOrderDto } from './dto/create-order.dto';
import { PayOrderDto } from './dto/pay-order.dto';
import { OrdersService } from './orders.service';

type AuthRequest = { user: { sub: number } };

@ApiTags('orders')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('orders')
export class OrdersController {
  constructor(private readonly ordersService: OrdersService) {}

  @Post()
  @ApiOperation({ summary: 'Reservar sillas (la orden vence en 5 minutos)' })
  create(@Req() req: AuthRequest, @Body() dto: CreateOrderDto) {
    return this.ordersService.create(req.user.sub, dto);
  }

  // Esta ruta va antes de ':id' para que "me" no se interprete como un id.
  @Get('me')
  @ApiOperation({ summary: 'Historial de compras del usuario' })
  findMine(@Req() req: AuthRequest) {
    return this.ordersService.findMine(req.user.sub);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Detalle de una orden propia' })
  findOne(@Req() req: AuthRequest, @Param('id', ParseIntPipe) id: number) {
    return this.ordersService.findOne(req.user.sub, id);
  }

  @Post(':id/pay')
  @ApiOperation({ summary: 'Pago simulado: aprueba la orden y genera los QR' })
  pay(
    @Req() req: AuthRequest,
    @Param('id', ParseIntPipe) id: number,
    @Body() dto: PayOrderDto,
  ) {
    return this.ordersService.pay(req.user.sub, id, dto);
  }

  @Post(':id/cancel')
  @ApiOperation({ summary: 'Cancelar una orden pendiente y liberar las sillas' })
  cancel(@Req() req: AuthRequest, @Param('id', ParseIntPipe) id: number) {
    return this.ordersService.cancel(req.user.sub, id);
  }
}
