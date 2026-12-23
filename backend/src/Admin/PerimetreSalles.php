<?php

namespace App\Admin;

use App\Entity\Contest;
use App\Entity\ContestInscription;
use App\Entity\Grimpe;
use App\Entity\Ouverture;
use App\Entity\Salle;
use App\Entity\Seance;
use App\Entity\Suivi;
use App\Entity\Utilisateur;
use Doctrine\ORM\EntityManagerInterface;
use Doctrine\ORM\QueryBuilder;
use Symfony\Bundle\SecurityBundle\Security;

/**
 * Périmètre du back-office : la direction voit tout, le staff ne voit que
 * les salles qu'il gère (CR du 2026-12-17). Pour les séances et les grimpes,
 * il faut en plus que le grimpeur ait partagé ses séances avec la salle (Suivi).
 */
class PerimetreSalles
{
    public function __construct(
        private Security $security,
        private EntityManagerInterface $em,
    )
    {
    }

    public function estDirection(): bool
    {
        return $this->security->isGranted('ROLE_DIRECTION');
    }

    /**
     * Ids des salles visibles, ou null si toutes (direction).
     *
     * @return int[]|null
     */
    public function idsSalles(): ?array
    {
        if ($this->estDirection()) {
            return null;
        }

        $utilisateur = $this->security->getUser();
        if (!$utilisateur instanceof Utilisateur) {
            return [];
        }

        return array_values(array_map(
            static fn (Salle $salle) => $salle->getId(),
            $utilisateur->getSallesGerees()->toArray(),
        ));
    }

    public function gereSalle(?Salle $salle): bool
    {
        $ids = $this->idsSalles();

        return $ids === null || ($salle !== null && in_array($salle->getId(), $ids, true));
    }

    /**
     * Restreint une requête de liste EasyAdmin (alias "entity") au périmètre.
     */
    public function filtrer(QueryBuilder $qb, string $classe): QueryBuilder
    {
        $ids = $this->idsSalles();
        if ($ids === null) {
            return $qb;
        }

        // Aucun id : on garde une requête valide mais vide
        $ids = $ids === [] ? [0] : $ids;

        switch ($classe) {
            case Salle::class:
                $qb->andWhere('entity.id IN (:perimetre)');
                break;

            case Ouverture::class:
            case ContestInscription::class:
            case Suivi::class:
                $qb->andWhere('entity.salle IN (:perimetre)');
                break;

            case Seance::class:
                $qb->andWhere('entity.salle IN (:perimetre)')
                    ->andWhere(sprintf('EXISTS (%s)', $this->dqlPartage('entity')));
                break;

            case Grimpe::class:
                $qb->join('entity.seance', 'perimetre_seance')
                    ->andWhere('perimetre_seance.salle IN (:perimetre)')
                    ->andWhere(sprintf('EXISTS (%s)', $this->dqlPartage('perimetre_seance')));
                break;

            case Contest::class:
                // Contests proposés dans une de ses salles, ou dans toutes les salles
                $qb->andWhere(
                    'NOT EXISTS (SELECT 1 FROM App\Entity\Salle perimetre_s1 WHERE perimetre_s1 MEMBER OF entity.salles)'
                    .' OR EXISTS (SELECT 1 FROM App\Entity\Salle perimetre_s2 WHERE perimetre_s2 MEMBER OF entity.salles AND perimetre_s2.id IN (:perimetre))'
                );
                break;

            default:
                return $qb;
        }

        return $qb->setParameter('perimetre', $ids);
    }

    /**
     * L'entité fait-elle partie du périmètre (consultation) ?
     */
    public function peutVoir(object $entite): bool
    {
        if ($this->estDirection()) {
            return true;
        }

        return match (true) {
            $entite instanceof Salle => $this->gereSalle($entite),
            $entite instanceof Ouverture,
            $entite instanceof ContestInscription,
            $entite instanceof Suivi => $this->gereSalle($entite->getSalle()),
            $entite instanceof Seance => $this->seancePartagee($entite),
            $entite instanceof Grimpe => $entite->getSeance() !== null && $this->seancePartagee($entite->getSeance()),
            $entite instanceof Contest => $entite->isDansToutesLesSalles() || $this->contestDansPerimetre($entite, false),
            default => true,
        };
    }

    /**
     * Le staff peut-il modifier ou supprimer l'entité ?
     * Un contest n'est modifiable que s'il ne concerne que ses salles.
     */
    public function peutModifier(object $entite): bool
    {
        if ($this->estDirection()) {
            return true;
        }

        if ($entite instanceof Contest) {
            return !$entite->isDansToutesLesSalles() && $this->contestDansPerimetre($entite, true);
        }

        return $this->peutVoir($entite);
    }

    private function seancePartagee(Seance $seance): bool
    {
        if (!$this->gereSalle($seance->getSalle())) {
            return false;
        }

        return $this->em->getRepository(Suivi::class)->count([
            'utilisateur' => $seance->getUtilisateur(),
            'salle' => $seance->getSalle(),
        ]) > 0;
    }

    /**
     * @param bool $toutes true : toutes les salles du contest doivent être gérées ; false : au moins une
     */
    private function contestDansPerimetre(Contest $contest, bool $toutes): bool
    {
        foreach ($contest->getSalles() as $salle) {
            $geree = $this->gereSalle($salle);
            if ($toutes && !$geree) {
                return false;
            }
            if (!$toutes && $geree) {
                return true;
            }
        }

        return $toutes;
    }

    private function dqlPartage(string $aliasSeance): string
    {
        $alias = 'perimetre_suivi_'.$aliasSeance;

        return sprintf(
            'SELECT 1 FROM App\Entity\Suivi %1$s WHERE %1$s.utilisateur = %2$s.utilisateur AND %1$s.salle = %2$s.salle',
            $alias,
            $aliasSeance,
        );
    }
}
