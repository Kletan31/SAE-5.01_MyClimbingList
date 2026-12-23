<?php

namespace App\Api\EventSubscriber;

use App\Entity\Utilisateur;
use Lexik\Bundle\JWTAuthenticationBundle\Services\JWTTokenManagerInterface;
use Symfony\Bundle\SecurityBundle\Security;
use Symfony\Component\EventDispatcher\EventSubscriberInterface;
use Symfony\Component\HttpKernel\Event\ResponseEvent;
use Symfony\Component\HttpKernel\KernelEvents;

/**
 * Renouvelle le jeton JWT à chaque réponse authentifiée de l'API (CR du 17/12) :
 * le nouveau jeton est dans l'en-tête X-Token. L'application le garde et l'utilise pour l'appel suivant,
 * ce qui évite l'expiration (15 min) tant que l'utilisateur est actif.
 */
class RenouvellementJetonSubscriber implements EventSubscriberInterface
{
    public const ENTETE = 'X-Token';

    public function __construct(private Security $security, private JWTTokenManagerInterface $jwt)
    {
    }

    public static function getSubscribedEvents(): array
    {
        return [KernelEvents::RESPONSE => 'onResponse'];
    }

    public function onResponse(ResponseEvent $event): void
    {
        $request = $event->getRequest();
        if (!$event->isMainRequest()
            || !str_starts_with($request->getPathInfo(), '/api')
            || !$request->headers->has('Authorization')) {
            return;
        }

        $utilisateur = $this->security->getUser();
        if (!$utilisateur instanceof Utilisateur || !$utilisateur->isActif()) {
            return;
        }

        $response = $event->getResponse();
        $response->headers->set(self::ENTETE, $this->jwt->create($utilisateur));
        $response->headers->set('Access-Control-Expose-Headers', self::ENTETE);
    }
}
