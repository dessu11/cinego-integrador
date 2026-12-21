import { Module } from '@nestjs/common';
import { ShowtimesModule } from '../showtimes/showtimes.module';
import { OrdersController } from './orders.controller';
import { OrdersService } from './orders.service';

@Module({
  imports: [ShowtimesModule],
  controllers: [OrdersController],
  providers: [OrdersService],
})
export class OrdersModule {}
