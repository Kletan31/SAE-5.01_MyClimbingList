<?php

namespace App\Admin;

use Doctrine\ORM\QueryBuilder;
use EasyCorp\Bundle\EasyAdminBundle\Collection\FieldCollection;
use EasyCorp\Bundle\EasyAdminBundle\Collection\FilterCollection;
use EasyCorp\Bundle\EasyAdminBundle\Config\Action;
use EasyCorp\Bundle\EasyAdminBundle\Config\Actions;
use EasyCorp\Bundle\EasyAdminBundle\Config\Crud;
use EasyCorp\Bundle\EasyAdminBundle\Dto\EntityDto;
use EasyCorp\Bundle\EasyAdminBundle\Dto\SearchDto;
use Symfony\Contracts\Service\Attribute\Required;

/**
 * À utiliser dans un CrudController : filtre la liste selon les salles gérées
 * et fournit des raccourcis pour les droits staff / direction.
 */
trait CloisonneParSalle
{
    protected PerimetreSalles $perimetre;

    #[Required]
    public function setPerimetre(PerimetreSalles $perimetre): void
    {
        $this->perimetre = $perimetre;
    }

    public function createIndexQueryBuilder(SearchDto $searchDto, EntityDto $entityDto, FieldCollection $fields, FilterCollection $filters): QueryBuilder
    {
        return $this->perimetre->filtrer(
            parent::createIndexQueryBuilder($searchDto, $entityDto, $fields, $filters),
            static::getEntityFqcn(),
        );
    }

    /**
     * Consultation seule pour le staff : création, modification et suppression
     * réservées à la direction.
     */
    protected function lectureSeulePourStaff(Actions $actions): Actions
    {
        return $actions
            ->add(Crud::PAGE_INDEX, Action::DETAIL)
            ->setPermission(Action::NEW, 'ROLE_DIRECTION')
            ->setPermission(Action::EDIT, 'ROLE_DIRECTION')
            ->setPermission(Action::DELETE, 'ROLE_DIRECTION')
            ->setPermission(Action::BATCH_DELETE, 'ROLE_DIRECTION');
    }

    /**
     * Limite les salles proposées dans un champ de formulaire.
     */
    protected function sallesDuPerimetre(QueryBuilder $qb): QueryBuilder
    {
        $ids = $this->perimetre->idsSalles();
        if ($ids === null) {
            return $qb;
        }

        return $qb->andWhere('entity.id IN (:perimetre)')->setParameter('perimetre', $ids === [] ? [0] : $ids);
    }
}
