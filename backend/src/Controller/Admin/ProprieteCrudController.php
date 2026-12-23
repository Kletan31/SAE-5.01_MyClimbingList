<?php

namespace App\Controller\Admin;

use App\Entity\Propriete;
use EasyCorp\Bundle\EasyAdminBundle\Controller\AbstractCrudController;
use EasyCorp\Bundle\EasyAdminBundle\Field\ColorField;
use EasyCorp\Bundle\EasyAdminBundle\Field\IdField;
use EasyCorp\Bundle\EasyAdminBundle\Field\TextField;

/**
 * @extends AbstractCrudController<Propriete>
 */
class ProprieteCrudController extends AbstractCrudController
{
    public static function getEntityFqcn(): string
    {
        return Propriete::class;
    }

    public function configureFields(string $pageName): iterable
    {
        return [
            IdField::new('id')->hideOnForm(),
            TextField::new('nom'),
            ColorField::new('couleurHex', 'Couleur'),
        ];
    }
}
