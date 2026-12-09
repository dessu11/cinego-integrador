import {
  Controller,
  Get,
  Param,
  ParseBoolPipe,
  ParseIntPipe,
  Query,
} from '@nestjs/common';
import { ApiOperation, ApiQuery, ApiTags } from '@nestjs/swagger';
import { MoviesService } from './movies.service';

@ApiTags('movies')
@Controller('movies')
export class MoviesController {
  constructor(private readonly moviesService: MoviesService) {}

  @Get()
  @ApiOperation({ summary: 'Cartelera: películas con funciones próximas' })
  @ApiQuery({ name: 'genreId', required: false, type: Number })
  @ApiQuery({ name: 'featured', required: false, type: Boolean })
  findAll(
    @Query('genreId', new ParseIntPipe({ optional: true })) genreId?: number,
    @Query('featured', new ParseBoolPipe({ optional: true })) featured?: boolean,
  ) {
    return this.moviesService.findAll(genreId, featured);
  }

  @Get(':id')
  @ApiOperation({ summary: 'Detalle de una película con sus funciones' })
  findOne(@Param('id', ParseIntPipe) id: number) {
    return this.moviesService.findOne(id);
  }
}