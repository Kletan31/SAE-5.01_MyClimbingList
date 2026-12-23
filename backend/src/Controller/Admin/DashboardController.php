<?php

namespace App\Controller\Admin;

use App\Entity\Ouverture;
use App\Entity\Salle;
use App\Entity\Utilisateur;
use App\Entity\Enum\StatutOuverture;
use Doctrine\ORM\EntityManagerInterface;
use EasyCorp\Bundle\EasyAdminBundle\Attribute\AdminDashboard;
use EasyCorp\Bundle\EasyAdminBundle\Config\Assets;
use EasyCorp\Bundle\EasyAdminBundle\Config\Dashboard;
use EasyCorp\Bundle\EasyAdminBundle\Config\MenuItem;
use EasyCorp\Bundle\EasyAdminBundle\Controller\AbstractDashboardController;
use Symfony\Component\HttpFoundation\Response;

#[AdminDashboard(routePath: '/admin', routeName: 'admin')]
class DashboardController extends AbstractDashboardController
{
    public function __construct(private EntityManagerInterface $em)
    {
    }

    public function index(): Response
    {
        return $this->render('admin/dashboard.html.twig', [
            'nbSalles' => $this->em->getRepository(Salle::class)->count([]),
            'nbOuvertures' => $this->em->getRepository(Ouverture::class)->count([]),
            'nbOuverturesActives' => $this->em->getRepository(Ouverture::class)->count(['statut' => StatutOuverture::Actif]),
            'nbUtilisateurs' => $this->em->getRepository(Utilisateur::class)->count([]),
        ]);
    }

    public function configureDashboard(): Dashboard
    {
        return Dashboard::new()
            ->setTitle($this->renderView('admin/_logo.html.twig'))
            ->setFaviconPath('admin/favicon.svg')
            // Mode clair / sombre : suit le système, modifiable dans le menu ⚙
            ->setDefaultColorScheme('auto');
    }

    public function configureAssets(): Assets
    {
        return Assets::new()->addCssFile('admin/altissimo.css');
    }

    public function configureMenuItems(): iterable
    {
        yield MenuItem::linkToDashboard('Dashboard', 'fa fa-home');

        yield MenuItem::section('Salles');
        yield MenuItem::linkTo(SalleCrudController::class, 'Salles', 'fas fa-building');
        yield MenuItem::linkTo(OuvertureCrudController::class, 'Ouvertures', 'fas fa-route');
        yield MenuItem::linkTo(ProprieteCrudController::class, 'Propriétés', 'fas fa-tags');

        yield MenuItem::section('Grimpeurs');
        yield MenuItem::linkTo(UtilisateurCrudController::class, 'Utilisateurs', 'fas fa-users');
        yield MenuItem::linkTo(SeanceCrudController::class, 'Séances', 'fas fa-calendar-check');
        yield MenuItem::linkTo(GrimpeCrudController::class, 'Grimpes', 'fas fa-mountain');
        yield MenuItem::linkTo(SuiviCrudController::class, 'Suivis', 'fas fa-eye');

        yield MenuItem::section('Contests');
        yield MenuItem::linkTo(ContestCrudController::class, 'Contests', 'fas fa-trophy');
        yield MenuItem::linkTo(ContestInscriptionCrudController::class, 'Inscriptions', 'fas fa-user-check');
    }
}
