<?php

namespace App\Controller\Admin;

use App\Admin\CloisonneParSalle;
use App\Entity\ContestInscription;
use EasyCorp\Bundle\EasyAdminBundle\Config\Action;
use EasyCorp\Bundle\EasyAdminBundle\Config\Actions;
use EasyCorp\Bundle\EasyAdminBundle\Config\Crud;
use EasyCorp\Bundle\EasyAdminBundle\Controller\AbstractCrudController;
use EasyCorp\Bundle\EasyAdminBundle\Field\AssociationField;
use EasyCorp\Bundle\EasyAdminBundle\Field\ChoiceField;
use EasyCorp\Bundle\EasyAdminBundle\Field\DateTimeField;
use EasyCorp\Bundle\EasyAdminBundle\Field\IdField;

/**
 * @extends AbstractCrudController<ContestInscription>
 */
class ContestInscriptionCrudController extends AbstractCrudController
{
    use CloisonneParSalle;

    public static function getEntityFqcn(): string
    {
        return ContestInscription::class;
    }

    public function configureActions(Actions $actions): Actions
    {
        return $actions->add(Crud::PAGE_INDEX, Action::DETAIL);
    }

    public function configureFields(string $pageName): iterable
    {
        return [
            IdField::new('id')->hideOnForm(),
            AssociationField::new('contest'),
            AssociationField::new('utilisateur'),
            AssociationField::new('salle')
                ->setQueryBuilder(fn ($qb) => $this->sallesDuPerimetre($qb)),
            ChoiceField::new('statut')->setHelp('Les inscriptions aux contests payants sont validées par le staff.'),
            DateTimeField::new('creeLe', 'Inscrit le')->hideOnForm(),
        ];
    }
}
