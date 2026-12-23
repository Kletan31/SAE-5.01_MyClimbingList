<?php

namespace App\Tests\Unit;

use App\Util\Cotation;
use PHPUnit\Framework\Attributes\DataProvider;
use PHPUnit\Framework\TestCase;

class CotationTest extends TestCase
{
    public static function paires(): iterable
    {
        yield ['6a', '6a+'];
        yield ['6a+', '6b'];
        yield ['6c+', '7a'];
        yield ['4C+', '5A'];
        yield ['5c', '6A'];
    }

    #[DataProvider('paires')]
    public function testOrdreDesCotations(string $plusFacile, string $plusDure): void
    {
        $this->assertLessThan(0, Cotation::comparer($plusFacile, $plusDure));
        $this->assertGreaterThan(0, Cotation::comparer($plusDure, $plusFacile));
    }

    public function testInsensibleALaCasse(): void
    {
        $this->assertSame(0, Cotation::comparer('6B+', '6b+'));
    }

    public function testCotationInconnue(): void
    {
        $this->assertNull(Cotation::valeur('jaune'));
        $this->assertFalse(Cotation::estValide(''));
        $this->assertFalse(Cotation::estDansPlage('?', '5a', '5c+'));
    }

    public function testPlage(): void
    {
        $this->assertTrue(Cotation::estDansPlage('5b', '5a', '5c+'));
        $this->assertTrue(Cotation::estDansPlage('5C+', '5a', '5c+'));
        $this->assertFalse(Cotation::estDansPlage('6a', '5a', '5c+'));
        $this->assertTrue(Cotation::estDansPlage('8a', '7a', null));
        $this->assertTrue(Cotation::estDansPlage('n importe', null, null));
    }
}
