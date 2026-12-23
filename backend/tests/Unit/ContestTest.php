<?php

namespace App\Tests\Unit;

use App\Entity\Contest;
use App\Entity\Enum\StatutContest;
use App\Entity\Enum\TypeOuverture;
use App\Entity\Ouverture;
use App\Entity\Salle;
use PHPUnit\Framework\TestCase;

class ContestTest extends TestCase
{
    private function ouverture(Salle $salle, TypeOuverture $type, string $cotation): Ouverture
    {
        return (new Ouverture())->setSalle($salle)->setType($type)->setCotation($cotation);
    }

    public function testStatutDeduitDesDates(): void
    {
        $aujourdhui = new \DateTimeImmutable('2026-12-10');
        $contest = new Contest();

        $this->assertSame(StatutContest::Permanent, $contest->getStatut($aujourdhui));

        $contest->setDateDebut(new \DateTimeImmutable('2026-12-01'))->setDateFin(new \DateTimeImmutable('2026-12-15'));
        $this->assertSame(StatutContest::EnCours, $contest->getStatut($aujourdhui));

        $contest->setDateDebut(new \DateTimeImmutable('2026-12-20'))->setDateFin(new \DateTimeImmutable('2026-12-20'));
        $this->assertSame(StatutContest::AVenir, $contest->getStatut($aujourdhui));

        $contest->setDateDebut(new \DateTimeImmutable('2026-11-01'))->setDateFin(new \DateTimeImmutable('2026-11-02'));
        $this->assertSame(StatutContest::Termine, $contest->getStatut($aujourdhui));
    }

    public function testContestPermanentParPlageDeCotations(): void
    {
        $salle = new Salle();
        $contest = (new Contest())->setDiscipline(TypeOuverture::Voie)->setCotationMin('6a')->setCotationMax('6c+');

        $this->assertTrue($contest->isDansToutesLesSalles());
        $this->assertTrue($contest->concerne($this->ouverture($salle, TypeOuverture::Voie, '6b')));
        $this->assertFalse($contest->concerne($this->ouverture($salle, TypeOuverture::Voie, '7a')));
        $this->assertFalse($contest->concerne($this->ouverture($salle, TypeOuverture::Bloc, '6B')));
    }

    public function testContestEvenementielParListeEtSalles(): void
    {
        $salleA = new Salle();
        $salleB = new Salle();
        $choisie = $this->ouverture($salleA, TypeOuverture::Bloc, '5C');
        $contest = (new Contest())->setDiscipline(TypeOuverture::Bloc)->addSalle($salleA)->addOuverture($choisie);

        $this->assertTrue($contest->concerne($choisie));
        $this->assertFalse($contest->concerne($this->ouverture($salleA, TypeOuverture::Bloc, '5C')));
        $this->assertFalse($contest->isProposeDans($salleB));
    }
}
