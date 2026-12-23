<?php

namespace App\Api\EventSubscriber;

use App\Api\Exception\ValidationException;
use Symfony\Component\DependencyInjection\Attribute\Autowire;
use Symfony\Component\EventDispatcher\EventSubscriberInterface;
use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\HttpKernel\Event\ExceptionEvent;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;
use Symfony\Component\HttpKernel\KernelEvents;

/**
 * Toutes les erreurs de l'API sont renvoyées en JSON : {"code": 404, "erreur": "...", "details": {...}}.
 */
class ApiExceptionSubscriber implements EventSubscriberInterface
{
    public function __construct(#[Autowire('%kernel.debug%')] private bool $debug)
    {
    }

    public static function getSubscribedEvents(): array
    {
        // Priorité basse : la sécurité convertit d'abord ses propres exceptions (401/403)
        return [KernelEvents::EXCEPTION => ['onException', -10]];
    }

    public function onException(ExceptionEvent $event): void
    {
        if (!str_starts_with($event->getRequest()->getPathInfo(), '/api')) {
            return;
        }

        $exception = $event->getThrowable();
        $code = $exception instanceof HttpExceptionInterface ? $exception->getStatusCode() : 500;

        $corps = [
            'code' => $code,
            'erreur' => $code >= 500 && !$this->debug ? 'Erreur interne du serveur.' : $this->message($exception, $code),
        ];
        if ($exception instanceof ValidationException) {
            $corps['details'] = $exception->getErreurs();
        }

        $headers = $exception instanceof HttpExceptionInterface ? $exception->getHeaders() : [];
        $event->setResponse(new JsonResponse($corps, $code, $headers));
    }

    private function message(\Throwable $exception, int $code): string
    {
        if ($exception->getMessage() !== '' && !str_contains($exception->getMessage(), 'object not found by')) {
            return $exception->getMessage();
        }

        return match ($code) {
            404 => 'Ressource introuvable.',
            405 => 'Méthode non autorisée.',
            403 => 'Accès refusé.',
            default => 'Erreur.',
        };
    }
}
