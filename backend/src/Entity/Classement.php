<?php

namespace App\Entity;

use App\Entity\Enum\TypeOuverture;
use App\Repository\ClassementRepository;
use Doctrine\DBAL\Types\Types;
use Doctrine\ORM\Mapping as ORM;

/**
 * Ligne du classement Alti Ligue : un instantané par jour et par discipline, calculé par le serveur.
 */
#[ORM\Entity(repositoryClass: ClassementRepository::class)]
#[ORM\UniqueConstraint(name: 'UNIQ_CLASSEMENT_TYPE_DATE_UTILISATEUR', fields: ['type', 'date', 'utilisateur'])]
#[ORM\Index(name: 'IDX_CLASSEMENT_TYPE_DATE_RANG', fields: ['type', 'date', 'rang'])]
class Classement
{
    #[ORM\Id]
    #[ORM\GeneratedValue]
    #[ORM\Column]
    private ?int $id = null;

    #[ORM\Column(length: 5, enumType: TypeOuverture::class)]
    private ?TypeOuverture $type = null;

    #[ORM\Column(type: Types::DATE_IMMUTABLE)]
    private ?\DateTimeImmutable $date = null;

    #[ORM\Column]
    private int $rang = 0;

    #[ORM\ManyToOne]
    #[ORM\JoinColumn(nullable: false, onDelete: 'CASCADE')]
    private ?Utilisateur $utilisateur = null;

    // Salle favorite du grimpeur au moment du calcul
    #[ORM\ManyToOne]
    #[ORM\JoinColumn(nullable: true, onDelete: 'SET NULL')]
    private ?Salle $salle = null;

    #[ORM\Column]
    private int $score = 0;

    #[ORM\Column]
    private int $top = 0;

    #[ORM\Column(length: 50, nullable: true)]
    private ?string $cotationMax = null;

    #[ORM\Column(options: ['default' => false])]
    private bool $enProgression = false;

    public function getId(): ?int
    {
        return $this->id;
    }

    public function getType(): ?TypeOuverture
    {
        return $this->type;
    }

    public function setType(TypeOuverture $type): static
    {
        $this->type = $type;

        return $this;
    }

    public function getDate(): ?\DateTimeImmutable
    {
        return $this->date;
    }

    public function setDate(\DateTimeImmutable $date): static
    {
        $this->date = $date;

        return $this;
    }

    public function getRang(): int
    {
        return $this->rang;
    }

    public function setRang(int $rang): static
    {
        $this->rang = $rang;

        return $this;
    }

    public function getUtilisateur(): ?Utilisateur
    {
        return $this->utilisateur;
    }

    public function setUtilisateur(?Utilisateur $utilisateur): static
    {
        $this->utilisateur = $utilisateur;

        return $this;
    }

    public function getSalle(): ?Salle
    {
        return $this->salle;
    }

    public function setSalle(?Salle $salle): static
    {
        $this->salle = $salle;

        return $this;
    }

    public function getScore(): int
    {
        return $this->score;
    }

    public function setScore(int $score): static
    {
        $this->score = $score;

        return $this;
    }

    public function getTop(): int
    {
        return $this->top;
    }

    public function setTop(int $top): static
    {
        $this->top = $top;

        return $this;
    }

    public function getCotationMax(): ?string
    {
        return $this->cotationMax;
    }

    public function setCotationMax(?string $cotationMax): static
    {
        $this->cotationMax = $cotationMax;

        return $this;
    }

    public function isEnProgression(): bool
    {
        return $this->enProgression;
    }

    public function setEnProgression(bool $enProgression): static
    {
        $this->enProgression = $enProgression;

        return $this;
    }

    public function __toString(): string
    {
        return sprintf('#%d %s', $this->rang, $this->utilisateur ?? '?');
    }
}
