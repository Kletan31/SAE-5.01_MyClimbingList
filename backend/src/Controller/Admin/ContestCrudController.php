<?php

namespace App\Controller\Admin;

use App\Admin\CloisonneParSalle;
use App\Entity\Contest;
use EasyCorp\Bundle\EasyAdminBundle\Config\Action;
use EasyCorp\Bundle\EasyAdminBundle\Config\Actions;
use EasyCorp\Bundle\EasyAdminBundle\Config\Crud;
use EasyCorp\Bundle\EasyAdminBundle\Controller\AbstractCrudController;
use EasyCorp\Bundle\EasyAdminBundle\Field\AssociationField;
use EasyCorp\Bundle\EasyAdminBundle\Field\BooleanField;
use EasyCorp\Bundle\EasyAdminBundle\Field\ChoiceField;
use EasyCorp\Bundle\EasyAdminBundle\Field\DateField;
use EasyCorp\Bundle\EasyAdminBundle\Field\IdField;
use EasyCorp\Bundle\EasyAdminBundle\Field\IntegerField;
use EasyCorp\Bundle\EasyAdminBundle\Field\TextField;
use EasyCorp\Bundle\EasyAdminBundle\Field\TextareaField;

/**
 * @extends AbstractCrudController<Contest>
 */
class ContestCrudController extends AbstractCrudController
{
    use CloisonneParSalle;

    public static function getEntityFqcn(): string
    {
        return Contest::class;
    }

    public function configureActions(Actions $actions): Actions
    {
        return $actions->add(Crud::PAGE_INDEX, Action::DETAIL);
    }

    public function configureFields(string $pageName): iterable
    {
        return [
            IdField::new('id')->hideOnForm(),
            TextField::new('nom'),
            ChoiceField::new('discipline'),
            TextField::new('descriptionCourte', 'Description courte')->hideOnIndex(),
            TextareaField::new('description')->hideOnIndex(),
            AssociationField::new('salles')
                ->setQueryBuilder(fn ($qb) => $this->sallesDuPerimetre($qb))
                ->setRequired(!$this->perimetre->estDirection())
                ->setHelp($this->perimetre->estDirection()
                    ? 'Laisser vide pour proposer le contest dans toutes les salles.'
                    : 'Un contest commun à toutes les salles est créé par la direction.'),
            DateField::new('dateDebut', 'Début')->setHelp('Vide = contest permanent.'),
            DateField::new('dateFin', 'Fin')->setHelp('Vide = contest permanent.'),
            TextField::new('cotationMin', 'Cotation min')->hideOnIndex(),
            TextField::new('cotationMax', 'Cotation max')->hideOnIndex(),
            AssociationField::new('ouvertures')
                ->hideOnIndex()
                ->setHelp('Si renseigné, remplace la plage de cotations.'),
            BooleanField::new('visible'),
            BooleanField::new('payant'),
            BooleanField::new('parEquipe', 'Par équipe')->hideOnIndex(),
            BooleanField::new('avecZone', 'Zones')->hideOnIndex(),
            BooleanField::new('avecDegaines', 'Dégaines')->hideOnIndex(),
            BooleanField::new('masquerCotations', 'Masquer les cotations')->hideOnIndex(),
            IntegerField::new('maxParticipants', 'Participants max')->hideOnIndex(),
            AssociationField::new('inscriptions')->onlyOnIndex(),
        ];
    }
}
