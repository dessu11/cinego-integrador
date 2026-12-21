import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsIn, IsString, Matches, ValidateIf } from 'class-validator';

export class PayOrderDto {
  @ApiProperty({ enum: ['CARD', 'NEQUI', 'PSE'], example: 'CARD' })
  @IsIn(['CARD', 'NEQUI', 'PSE'], { message: 'Método de pago no válido' })
  method: string;

  @ApiPropertyOptional({
    example: '4242424242424242',
    description: 'Solo para CARD. Si termina en 0000 el pago simulado se rechaza.',
  })
  @ValidateIf((dto: PayOrderDto) => dto.method === 'CARD')
  @IsString()
  @Matches(/^\d{13,19}$/, {
    message: 'El número de tarjeta debe tener entre 13 y 19 dígitos',
  })
  cardNumber?: string;
}
