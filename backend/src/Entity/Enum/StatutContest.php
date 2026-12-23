<?php
namespace App\Entity\Enum;

// Non stocké en base : déduit des dates du contest
enum StatutContest: string
{
    case Permanent = 'permanent';
    case AVenir = 'a_venir';
    case EnCours = 'en_cours';
    case Termine = 'termine';
}
