<?php

namespace App\Controller\Admin;

use App\Admin\CloisonneParSalle;
use App\Entity\Propriete;
use EasyCorp\Bundle\EasyAdminBundle\Config\Actions;
use EasyCorp\Bundle\EasyAdminBundle\Config\Crud;
use EasyCorp\Bundle\EasyAdminBundle\Controller\AbstractCrudController;
use EasyCorp\Bundle\EasyAdminBundle\Field\ColorField;
use EasyCorp\Bundle\EasyAdminBundle\Field\IdField;
use EasyCorp\Bundle\EasyAdminBundle\Field\TextField;

/**
 * @extends AbstractCrudController<Propriete>
 */
class ProprieteCrudController extends AbstractCrudController
{
    use CloisonneParSalle;

    public static function getEntityFqcn(): string
    {
        return Propriete::class;
    }

    public function configureActions(Actions $actions): Actions
    {
        return $this->lectureSeulePourStaff($actions);
    }

    public function configureCrud(Crud $crud): Crud
    {
        return $crud
            ->setEntityLabelInSingular('entite.propriete')
            ->setEntityLabelInPlural('entite.proprietes');
    }

    public function configureFields(string $pageName): iterable
    {
        return [

            IdField::new('id', 'ID')->hideOnForm(),
            TextField::new('nom', 'champ.nom'),
            ColorField::new('couleurHex', 'champ.couleur'),
        ];
    }
}
