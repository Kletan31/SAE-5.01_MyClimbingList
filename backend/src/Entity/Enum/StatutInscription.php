<?php
namespace App\Entity\Enum;

use Symfony\Contracts\Translation\TranslatableInterface;
use Symfony\Contracts\Translation\TranslatorInterface;

// Inscription à un contest : validée d'office, sauf contest payant (validation par le staff)
enum StatutInscription: string implements TranslatableInterface
{
    case Valide = 'valide';
    case EnAttente = 'en_attente';
    case Refuse = 'refuse';

    /**
     * Libellé traduit (back-office), clé "statut_inscription.<valeur>" dans translations/.
     */
    public function trans(TranslatorInterface $translator, ?string $locale = null): string
    {
        return $translator->trans('statut_inscription.' . $this->value, locale: $locale);
    }
}
