<?php

namespace App\Api\Exception;

use Symfony\Component\HttpKernel\Exception\UnprocessableEntityHttpException;

/**
 * Données invalides : renvoyée en 422 avec le détail des erreurs par champ.
 */
class ValidationException extends UnprocessableEntityHttpException
{
    /**
     * @param array<string, string> $erreurs message par champ
     */
    public function __construct(private readonly array $erreurs, string $message = 'Données invalides.')
    {
        parent::__construct($message);
    }

    /**
     * @return array<string, string>
     */
    public function getErreurs(): array
    {
        return $this->erreurs;
    }

    public static function champ(string $champ, string $message): self
    {
        return new self([$champ => $message]);
    }
}
