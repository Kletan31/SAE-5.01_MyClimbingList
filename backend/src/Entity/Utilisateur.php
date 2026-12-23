<?php

namespace App\Entity;

use App\Entity\Enum\StatutUtilisateur;
use App\Repository\UtilisateurRepository;
use Doctrine\ORM\Mapping as ORM;
use Doctrine\Common\Collections\ArrayCollection;
use Doctrine\Common\Collections\Collection;
use Symfony\Component\Security\Core\User\PasswordAuthenticatedUserInterface;
use Symfony\Component\Security\Core\User\UserInterface;

#[ORM\Entity(repositoryClass: UtilisateurRepository::class)]
#[ORM\UniqueConstraint(name: 'UNIQ_IDENTIFIER_EMAIL', fields: ['email'])]
#[ORM\UniqueConstraint(name: 'UNIQ_UTILISATEUR_NOM_UTILISATEUR', fields: ['nomUtilisateur'])]
class Utilisateur implements UserInterface, PasswordAuthenticatedUserInterface
{
    #[ORM\Id]
    #[ORM\GeneratedValue]
    #[ORM\Column]
    private ?int $id = null;

    #[ORM\Column(length: 180)]
    private ?string $email = null;

    #[ORM\Column(length: 50)]
    private ?string $nomUtilisateur = null;

    /**
     * @var list<string> The user roles
     */
    #[ORM\Column]
    private array $roles = [];

    /**
     * @var string The hashed password
     */
    #[ORM\Column]
    private ?string $password = null;

    // Mot de passe en clair : saisi dans le backoffice mais jamais enregistré en base
    private ?string $plainPassword = null;

    #[ORM\Column(length: 100, nullable: true)]
    private ?string $nom = null;

    #[ORM\Column(length: 100, nullable: true)]
    private ?string $prenom = null;

    #[ORM\Column(length: 1, nullable: true)]
    private ?string $genre = null;

    #[ORM\Column(length: 5)]
    private ?string $langue = 'fr';

    #[ORM\Column]
    private ?\DateTimeImmutable $dateInscription = null;

    #[ORM\ManyToOne]
    #[ORM\JoinColumn(nullable: true, onDelete: 'SET NULL')]
    private ?Salle $salleFavorite = null;

    #[ORM\Column(length: 10, enumType: StatutUtilisateur::class, options: ['default' => 'actif'])]
    private StatutUtilisateur $statut = StatutUtilisateur::Actif;

    #[ORM\Column(nullable: true)]
    private ?\DateTimeImmutable $dateDesinscription = null;

    /**
     * @var Collection<int, Salle>
     */
    #[ORM\ManyToMany(targetEntity: Salle::class)]
    #[ORM\JoinTable(name: 'utilisateur_salle_geree')]
    private Collection $sallesGerees;

    public function __construct()
    {
        $this->dateInscription = new \DateTimeImmutable();
        $this->sallesGerees = new ArrayCollection();
    }

    public function getId(): ?int
    {
        return $this->id;
    }

    public function getEmail(): ?string
    {
        return $this->email;
    }

    public function setEmail(string $email): static
    {
        $this->email = $email;

        return $this;
    }

    public function getNomUtilisateur(): ?string
    {
        return $this->nomUtilisateur;
    }

    public function setNomUtilisateur(string $nomUtilisateur): static
    {
        $this->nomUtilisateur = $nomUtilisateur;

        return $this;
    }

    /**
     * A visual identifier that represents this user.
     *
     * @see UserInterface
     */
    public function getUserIdentifier(): string
    {
        return (string) $this->email;
    }

    /**
     * @see UserInterface
     */
    public function getRoles(): array
    {
        $roles = $this->roles;
        // guarantee every user at least has ROLE_USER
        $roles[] = 'ROLE_USER';

        return array_unique($roles);
    }

    /**
     * @param list<string> $roles
     */
    public function setRoles(array $roles): static
    {
        $this->roles = $roles;

        return $this;
    }

    /**
     * @see PasswordAuthenticatedUserInterface
     */
    public function getPassword(): ?string
    {
        return $this->password;
    }

    public function setPassword(string $password): static
    {
        $this->password = $password;

        return $this;
    }

    public function getPlainPassword(): ?string
    {
        return $this->plainPassword;
    }

    public function setPlainPassword(?string $plainPassword): static
    {
        $this->plainPassword = $plainPassword;

        return $this;
    }

    /**
     * Ensure the session doesn't contain actual password hashes by CRC32C-hashing them, as supported since Symfony 7.3.
     */
    public function __serialize(): array
    {
        $data = (array) $this;
        $data["\0" . self::class . "\0password"] = hash('crc32c', $this->password);

        return $data;
    }

    #[\Deprecated]
    public function eraseCredentials(): void
    {
        // @deprecated, to be removed when upgrading to Symfony 8
    }

    public function getNom(): ?string
    {
        return $this->nom;
    }

    public function setNom(?string $nom): static
    {
        $this->nom = $nom;

        return $this;
    }

    public function getPrenom(): ?string
    {
        return $this->prenom;
    }

    public function setPrenom(?string $prenom): static
    {
        $this->prenom = $prenom;

        return $this;
    }

    public function getGenre(): ?string
    {
        return $this->genre;
    }

    public function setGenre(?string $genre): static
    {
        $this->genre = $genre;

        return $this;
    }

    public function getLangue(): ?string
    {
        return $this->langue;
    }

    public function setLangue(string $langue): static
    {
        $this->langue = $langue;

        return $this;
    }

    public function getDateInscription(): ?\DateTimeImmutable
    {
        return $this->dateInscription;
    }

    public function setDateInscription(\DateTimeImmutable $dateInscription): static
    {
        $this->dateInscription = $dateInscription;

        return $this;
    }

    public function getSalleFavorite(): ?Salle
    {
        return $this->salleFavorite;
    }

    public function setSalleFavorite(?Salle $salleFavorite): static
    {
        $this->salleFavorite = $salleFavorite;

        return $this;
    }

    public function getStatut(): StatutUtilisateur
    {
        return $this->statut;
    }

    public function setStatut(StatutUtilisateur $statut): static
    {
        $this->statut = $statut;

        if ($statut === StatutUtilisateur::Actif) {
            $this->dateDesinscription = null;
        } else {
            $this->dateDesinscription ??= new \DateTimeImmutable();
        }

        return $this;
    }

    public function isActif(): bool
    {
        return $this->statut === StatutUtilisateur::Actif;
    }

    public function getDateDesinscription(): ?\DateTimeImmutable
    {
        return $this->dateDesinscription;
    }

    public function setDateDesinscription(?\DateTimeImmutable $dateDesinscription): static
    {
        $this->dateDesinscription = $dateDesinscription;

        return $this;
    }

    /**
     * @return Collection<int, Salle>
     */
    public function getSallesGerees(): Collection
    {
        return $this->sallesGerees;
    }

    public function addSalleGeree(Salle $salle): static
    {
        if (!$this->sallesGerees->contains($salle)) {
            $this->sallesGerees->add($salle);
        }

        return $this;
    }

    public function removeSalleGeree(Salle $salle): static
    {
        $this->sallesGerees->removeElement($salle);

        return $this;
    }

    public function __toString(): string
    {
        $nomComplet = trim(($this->prenom ?? '') . ' ' . ($this->nom ?? ''));

        return $nomComplet !== '' ? $nomComplet : (string) $this->nomUtilisateur;
    }
}
