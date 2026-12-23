<?php

namespace App\Api\EventSubscriber;

use App\Api\Presenter;
use App\Entity\Utilisateur;
use Lexik\Bundle\JWTAuthenticationBundle\Event\AuthenticationSuccessEvent;
use Lexik\Bundle\JWTAuthenticationBundle\Events;
use Symfony\Component\EventDispatcher\EventSubscriberInterface;

/**
 * Ajoute le profil de l'utilisateur à la réponse de POST /api/auth/login : {"token": "...", "utilisateur": {...}}.
 */
class ConnexionReussieSubscriber implements EventSubscriberInterface
{
    public function __construct(private Presenter $presenter)
    {
    }

    public static function getSubscribedEvents(): array
    {
        return [Events::AUTHENTICATION_SUCCESS => 'onAuthenticationSuccess'];
    }

    public function onAuthenticationSuccess(AuthenticationSuccessEvent $event): void
    {
        $utilisateur = $event->getUser();
        if (!$utilisateur instanceof Utilisateur) {
            return;
        }

        $donnees = $event->getData();
        $donnees['utilisateur'] = $this->presenter->utilisateur($utilisateur);
        $event->setData($donnees);
    }
}
