import { Controller, Get, Param, ParseIntPipe } from '@nestjs/common';
import { ApiOperation, ApiTags } from '@nestjs/swagger';
import { ShowtimesService } from './showtimes.service';

@ApiTags('showtimes')
@Controller('showtimes')
export class ShowtimesController {
  constructor(private readonly showtimesService: ShowtimesService) {}

  @Get(':id/seats')
  @ApiOperation({ summary: 'Mapa de sillas de una función (libres y ocupadas)' })
  findSeats(@Param('id', ParseIntPipe) id: number) {
    return this.showtimesService.findSeats(id);
  }
}
