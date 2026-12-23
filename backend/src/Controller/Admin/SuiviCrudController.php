<?php

namespace App\Controller\Admin;

use App\Admin\CloisonneParSalle;
use App\Entity\Suivi;
use EasyCorp\Bundle\EasyAdminBundle\Config\Actions;
use EasyCorp\Bundle\EasyAdminBundle\Controller\AbstractCrudController;
use EasyCorp\Bundle\EasyAdminBundle\Field\AssociationField;
use EasyCorp\Bundle\EasyAdminBundle\Field\DateTimeField;
use EasyCorp\Bundle\EasyAdminBundle\Field\IdField;

/**
 * @extends AbstractCrudController<Suivi>
 */
class SuiviCrudController extends AbstractCrudController
{
    use CloisonneParSalle;

    public static function getEntityFqcn(): string
    {
        return Suivi::class;
    }

    public function configureActions(Actions $actions): Actions
    {
        return $this->lectureSeulePourStaff($actions);
    }

    public function configureFields(string $pageName): iterable
    {
        return [
            IdField::new('id')->hideOnForm(),
            AssociationField::new('utilisateur', 'Utilisateur suivi'),
            AssociationField::new('salle', 'Salle autorisée'),
            DateTimeField::new('creeLe', 'Autorisé le')->hideOnForm(),
        ];
    }
}
