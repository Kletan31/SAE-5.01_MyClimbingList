<?php

namespace App\Tests\Unit;

use PHPUnit\Framework\TestCase;
use Symfony\Component\Yaml\Yaml;

/**
 * Les fichiers de traduction du back-office doivent avoir exactement les mêmes clés.
 */
class TraductionsTest extends TestCase
{
    public function testToutesLesLanguesOntLesMemesCles(): void
    {
        $dossier = dirname(__DIR__, 2) . '/translations';
        $reference = array_keys(Yaml::parseFile($dossier . '/messages.fr.yaml'));
        sort($reference);

        foreach (['en', 'es', 'pt'] as $langue) {
            $cles = array_keys(Yaml::parseFile("{$dossier}/messages.{$langue}.yaml"));
            sort($cles);
            self::assertSame($reference, $cles, "messages.{$langue}.yaml n'a pas les mêmes clés que le français");
        }
    }
}
