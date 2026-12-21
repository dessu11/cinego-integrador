import { ApiProperty } from '@nestjs/swagger';
import {
  ArrayMaxSize,
  ArrayMinSize,
  ArrayUnique,
  IsArray,
  IsInt,
  Min,
} from 'class-validator';

export class CreateOrderDto {
  @ApiProperty({ example: 201 })
  @IsInt()
  @Min(1)
  showtimeId: number;

  @ApiProperty({
    example: [1, 2],
    description: 'Ids de las sillas elegidas (máximo 8)',
  })
  @IsArray()
  @ArrayMinSize(1, { message: 'Elige al menos una silla' })
  @ArrayMaxSize(8, { message: 'Máximo 8 sillas por compra' })
  @ArrayUnique()
  @IsInt({ each: true })
  seatIds: number[];
}
