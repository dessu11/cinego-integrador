import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { AppController } from './app.controller';
import { AppService } from './app.service';
import { PrismaModule } from './prisma.module';
import { MoviesModule } from './movies/movies.module';
import { AuthModule } from './auth/auth.module';
import { ShowtimesModule } from './showtimes/showtimes.module';
import { OrdersModule } from './orders/orders.module';

@Module({
  imports: [ConfigModule.forRoot({ isGlobal: true }), PrismaModule, MoviesModule, AuthModule, ShowtimesModule, OrdersModule],
  controllers: [AppController],
  providers: [AppService],
})
export class AppModule {}