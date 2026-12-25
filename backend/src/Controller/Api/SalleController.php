<?php

namespace App\Controller\Api;

use App\Api\Presenter;
use App\Entity\Salle;
use App\Repository\SalleRepository;
use Symfony\Bundle\FrameworkBundle\Controller\AbstractController;
use Symfony\Component\DependencyInjection\Attribute\Autowire;
use Symfony\Component\HttpFoundation\BinaryFileResponse;
use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;
use Symfony\Component\Routing\Attribute\Route;

#[Route('/api/salles')]
class SalleController extends AbstractController
{
    public function __construct(private Presenter $presenter)
    {
    }

    #[Route('', name: 'api_salles_liste', methods: ['GET'])]
    public function liste(SalleRepository $salles): JsonResponse
    {
        return $this->json(array_map(
            fn (Salle $salle) => $this->presenter->salle($salle),
            $salles->findBy([], ['nom' => 'ASC']),
        ));
    }

    #[Route('/{id}', name: 'api_salles_detail', requirements: ['id' => '\d+'], methods: ['GET'])]
    public function detail(Salle $salle): JsonResponse
    {
        return $this->json($this->presenter->salle($salle));
    }

    /**
     * Plan 2D de la salle (SVG). Les zones "R<n>" et "S<n>" correspondent au relais des lignes.
     */
    #[Route('/{id}/plan', name: 'api_salles_plan', requirements: ['id' => '\d+'], methods: ['GET'])]
    public function plan(Salle $salle, #[Autowire('%kernel.project_dir%/public')] string $dossierPublic): BinaryFileResponse
    {
        $fichier = $salle->getPlan() !== null ? basename($salle->getPlan()) : null;
        $chemin = $fichier !== null ? $dossierPublic . Presenter::DOSSIER_PLANS . $fichier : null;

        if ($chemin === null || !is_file($chemin)) {
            throw new NotFoundHttpException("Cette salle n'a pas de plan.");
        }

        $reponse = new BinaryFileResponse($chemin);
        $reponse->headers->set('Content-Type', 'image/svg+xml');
        $reponse->setPublic();
        $reponse->setMaxAge(3600);

        return $reponse;
    }
}
