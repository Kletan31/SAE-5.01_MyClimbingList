<?php

namespace App\Tests\Unit;

use App\Entity\Grimpe;
use App\Entity\Seance;
use PHPUnit\Framework\TestCase;

class SeanceTest extends TestCase
{
    public function testAjouterUneGrimpeSansDoublon(): void
    {
        $seance = new Seance();
        $grimpe = new Grimpe();

        $seance->addGrimpe($grimpe);
        $seance->addGrimpe($grimpe);

        $this->assertCount(1, $seance->getGrimpes());
        $this->assertTrue($seance->getGrimpes()->contains($grimpe));
        $this->assertSame($seance, $grimpe->getSeance());
    }

    public function testRetirerUneGrimpe(): void
    {
        $seance = new Seance();
        $grimpe = new Grimpe();
        $autreGrimpe = new Grimpe();
        $seance->addGrimpe($grimpe)->addGrimpe($autreGrimpe);

        $seance->removeGrimpe($grimpe);

        $this->assertCount(1, $seance->getGrimpes());
        $this->assertFalse($seance->getGrimpes()->contains($grimpe));
        $this->assertTrue($seance->getGrimpes()->contains($autreGrimpe));
        $this->assertNull($grimpe->getSeance());
        $this->assertSame($seance, $autreGrimpe->getSeance());
    }
}
