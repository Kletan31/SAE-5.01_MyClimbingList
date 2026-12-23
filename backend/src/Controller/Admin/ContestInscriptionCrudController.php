<?php

namespace App\Controller\Admin;

use App\Entity\ContestInscription;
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
    public static function getEntityFqcn(): string
    {
        return ContestInscription::class;
    }

    public function configureFields(string $pageName): iterable
    {
        return [
            IdField::new('id')->hideOnForm(),
            AssociationField::new('contest'),
            AssociationField::new('utilisateur'),
            AssociationField::new('salle'),
            ChoiceField::new('statut')->setHelp('Les inscriptions aux contests payants sont validées par le staff.'),
            DateTimeField::new('creeLe', 'Inscrit le')->hideOnForm(),
        ];
    }
}
