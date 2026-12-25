<?php
namespace App\Entity\Enum;

use Symfony\Contracts\Translation\TranslatableInterface;
use Symfony\Contracts\Translation\TranslatorInterface;

// Non stocké en base : déduit des dates du contest
enum StatutContest: string implements TranslatableInterface
{
    case Permanent = 'permanent';
    case AVenir = 'a_venir';
    case EnCours = 'en_cours';
    case Termine = 'termine';

    /**
     * Libellé traduit (back-office), clé "statut_contest.<valeur>" dans translations/.
     */
    public function trans(TranslatorInterface $translator, ?string $locale = null): string
    {
        return $translator->trans('statut_contest.' . $this->value, locale: $locale);
    }
}
