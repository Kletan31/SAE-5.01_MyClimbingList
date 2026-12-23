<?php

namespace App\Entity;

use App\Repository\ProprieteRepository;
use Doctrine\ORM\Mapping as ORM;

/**
 * Propriété d'une ouverture (anciennement "profil") : résistance, continuité, bloc...
 */
#[ORM\Entity(repositoryClass: ProprieteRepository::class)]
#[ORM\UniqueConstraint(name: 'UNIQ_PROPRIETE_NOM', fields: ['nom'])]
class Propriete
{
    #[ORM\Id]
    #[ORM\GeneratedValue]
    #[ORM\Column]
    private ?int $id = null;

    #[ORM\Column(length: 50)]
    private ?string $nom = null;

    #[ORM\Column(length: 7)]
    private ?string $couleurHex = null;

    public function getId(): ?int
    {
        return $this->id;
    }

    public function getNom(): ?string
    {
        return $this->nom;
    }

    public function setNom(string $nom): static
    {
        $this->nom = $nom;

        return $this;
    }

    public function getCouleurHex(): ?string
    {
        return $this->couleurHex;
    }

    public function setCouleurHex(string $couleurHex): static
    {
        $this->couleurHex = $couleurHex;

        return $this;
    }

    public function __toString(): string
    {
        return (string) $this->nom;
    }
}
