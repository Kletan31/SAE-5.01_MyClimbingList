<?php

declare(strict_types=1);

namespace DoctrineMigrations;

use Doctrine\DBAL\Schema\Schema;
use Doctrine\Migrations\AbstractMigration;

/**
 * Auto-generated Migration: Please modify to your needs!
 */
final class Version20261223101707 extends AbstractMigration
{
    public function getDescription(): string
    {
        return 'Conception BD v5 : propriétés, contests, classement, plan des salles, statut des utilisateurs';
    }

    public function up(Schema $schema): void
    {
        $this->addSql('CREATE TABLE classement (id INT AUTO_INCREMENT NOT NULL, type VARCHAR(5) NOT NULL, date DATE NOT NULL, rang INT NOT NULL, score INT NOT NULL, top INT NOT NULL, cotation_max VARCHAR(50) DEFAULT NULL, en_progression TINYINT DEFAULT 0 NOT NULL, utilisateur_id INT NOT NULL, salle_id INT DEFAULT NULL, INDEX IDX_CLASSEMENT_TYPE_DATE_RANG (type, date, rang), UNIQUE INDEX UNIQ_CLASSEMENT_TYPE_DATE_UTILISATEUR (type, date, utilisateur_id), INDEX IDX_55EE9D6DFB88E14F (utilisateur_id), INDEX IDX_55EE9D6DDC304035 (salle_id), PRIMARY KEY (id)) DEFAULT CHARACTER SET utf8mb4 COLLATE `utf8mb4_unicode_ci`');
        $this->addSql('CREATE TABLE contest (id INT AUTO_INCREMENT NOT NULL, nom VARCHAR(255) NOT NULL, description_courte VARCHAR(255) DEFAULT NULL, description LONGTEXT DEFAULT NULL, discipline VARCHAR(5) NOT NULL, format VARCHAR(30) DEFAULT NULL, date_debut DATE DEFAULT NULL, date_fin DATE DEFAULT NULL, cotation_min VARCHAR(50) DEFAULT NULL, cotation_max VARCHAR(50) DEFAULT NULL, visible TINYINT DEFAULT 1 NOT NULL, payant TINYINT DEFAULT 0 NOT NULL, par_equipe TINYINT DEFAULT 0 NOT NULL, permanent_actif TINYINT DEFAULT 1 NOT NULL, avec_zone TINYINT DEFAULT 0 NOT NULL, avec_degaines TINYINT DEFAULT 0 NOT NULL, masquer_cotations TINYINT DEFAULT 0 NOT NULL, trier_par_nom TINYINT DEFAULT 0 NOT NULL, combine TINYINT DEFAULT 0 NOT NULL, max_participants INT DEFAULT NULL, cree_le DATETIME NOT NULL, modifie_le DATETIME NOT NULL, cree_par_id INT DEFAULT NULL, contest_initial_id INT DEFAULT NULL, INDEX IDX_1A95CB5FC29C013 (cree_par_id), INDEX IDX_1A95CB5841176F2 (contest_initial_id), PRIMARY KEY (id)) DEFAULT CHARACTER SET utf8mb4 COLLATE `utf8mb4_unicode_ci`');
        $this->addSql('CREATE TABLE contest_salle (contest_id INT NOT NULL, salle_id INT NOT NULL, INDEX IDX_42EA0E741CD0F0DE (contest_id), INDEX IDX_42EA0E74DC304035 (salle_id), PRIMARY KEY (contest_id, salle_id)) DEFAULT CHARACTER SET utf8mb4 COLLATE `utf8mb4_unicode_ci`');
        $this->addSql('CREATE TABLE contest_ouverture (contest_id INT NOT NULL, ouverture_id INT NOT NULL, INDEX IDX_E116BABA1CD0F0DE (contest_id), INDEX IDX_E116BABAF892AC88 (ouverture_id), PRIMARY KEY (contest_id, ouverture_id)) DEFAULT CHARACTER SET utf8mb4 COLLATE `utf8mb4_unicode_ci`');
        $this->addSql('CREATE TABLE contest_equipe (id INT AUTO_INCREMENT NOT NULL, nom VARCHAR(255) NOT NULL, cree_le DATETIME NOT NULL, modifie_le DATETIME NOT NULL, contest_id INT NOT NULL, INDEX IDX_11F06F9F1CD0F0DE (contest_id), PRIMARY KEY (id)) DEFAULT CHARACTER SET utf8mb4 COLLATE `utf8mb4_unicode_ci`');
        $this->addSql('CREATE TABLE contest_equipe_membre (equipe_id INT NOT NULL, utilisateur_id INT NOT NULL, INDEX IDX_4F34C7576D861B89 (equipe_id), INDEX IDX_4F34C757FB88E14F (utilisateur_id), PRIMARY KEY (equipe_id, utilisateur_id)) DEFAULT CHARACTER SET utf8mb4 COLLATE `utf8mb4_unicode_ci`');
        $this->addSql('CREATE TABLE contest_inscription (id INT AUTO_INCREMENT NOT NULL, statut VARCHAR(10) NOT NULL, cree_le DATETIME NOT NULL, modifie_le DATETIME NOT NULL, contest_id INT NOT NULL, utilisateur_id INT NOT NULL, salle_id INT NOT NULL, UNIQUE INDEX UNIQ_INSCRIPTION_CONTEST_UTILISATEUR_SALLE (contest_id, utilisateur_id, salle_id), INDEX IDX_DCF210671CD0F0DE (contest_id), INDEX IDX_DCF21067FB88E14F (utilisateur_id), INDEX IDX_DCF21067DC304035 (salle_id), PRIMARY KEY (id)) DEFAULT CHARACTER SET utf8mb4 COLLATE `utf8mb4_unicode_ci`');
        $this->addSql('CREATE TABLE contest_resultat (id INT AUTO_INCREMENT NOT NULL, top TINYINT DEFAULT 1 NOT NULL, zone TINYINT DEFAULT 0 NOT NULL, degaines INT DEFAULT NULL, cree_le DATETIME NOT NULL, modifie_le DATETIME NOT NULL, contest_id INT NOT NULL, utilisateur_id INT NOT NULL, ouverture_id INT NOT NULL, UNIQUE INDEX UNIQ_RESULTAT_CONTEST_UTILISATEUR_OUVERTURE (contest_id, utilisateur_id, ouverture_id), INDEX IDX_D00E3EC11CD0F0DE (contest_id), INDEX IDX_D00E3EC1FB88E14F (utilisateur_id), INDEX IDX_D00E3EC1F892AC88 (ouverture_id), PRIMARY KEY (id)) DEFAULT CHARACTER SET utf8mb4 COLLATE `utf8mb4_unicode_ci`');
        $this->addSql('CREATE TABLE propriete (id INT AUTO_INCREMENT NOT NULL, nom VARCHAR(50) NOT NULL, couleur_hex VARCHAR(7) NOT NULL, UNIQUE INDEX UNIQ_PROPRIETE_NOM (nom), PRIMARY KEY (id)) DEFAULT CHARACTER SET utf8mb4 COLLATE `utf8mb4_unicode_ci`');
        $this->addSql('ALTER TABLE classement ADD CONSTRAINT FK_55EE9D6DFB88E14F FOREIGN KEY (utilisateur_id) REFERENCES utilisateur (id) ON DELETE CASCADE');
        $this->addSql('ALTER TABLE classement ADD CONSTRAINT FK_55EE9D6DDC304035 FOREIGN KEY (salle_id) REFERENCES salle (id) ON DELETE SET NULL');
        $this->addSql('ALTER TABLE contest ADD CONSTRAINT FK_1A95CB5FC29C013 FOREIGN KEY (cree_par_id) REFERENCES utilisateur (id) ON DELETE SET NULL');
        $this->addSql('ALTER TABLE contest ADD CONSTRAINT FK_1A95CB5841176F2 FOREIGN KEY (contest_initial_id) REFERENCES contest (id) ON DELETE SET NULL');
        $this->addSql('ALTER TABLE contest_salle ADD CONSTRAINT FK_42EA0E741CD0F0DE FOREIGN KEY (contest_id) REFERENCES contest (id) ON DELETE CASCADE');
        $this->addSql('ALTER TABLE contest_salle ADD CONSTRAINT FK_42EA0E74DC304035 FOREIGN KEY (salle_id) REFERENCES salle (id) ON DELETE CASCADE');
        $this->addSql('ALTER TABLE contest_ouverture ADD CONSTRAINT FK_E116BABA1CD0F0DE FOREIGN KEY (contest_id) REFERENCES contest (id) ON DELETE CASCADE');
        $this->addSql('ALTER TABLE contest_ouverture ADD CONSTRAINT FK_E116BABAF892AC88 FOREIGN KEY (ouverture_id) REFERENCES ouverture (id) ON DELETE CASCADE');
        $this->addSql('ALTER TABLE contest_equipe ADD CONSTRAINT FK_11F06F9F1CD0F0DE FOREIGN KEY (contest_id) REFERENCES contest (id) ON DELETE CASCADE');
        $this->addSql('ALTER TABLE contest_equipe_membre ADD CONSTRAINT FK_4F34C7576D861B89 FOREIGN KEY (equipe_id) REFERENCES contest_equipe (id) ON DELETE CASCADE');
        $this->addSql('ALTER TABLE contest_equipe_membre ADD CONSTRAINT FK_4F34C757FB88E14F FOREIGN KEY (utilisateur_id) REFERENCES utilisateur (id) ON DELETE CASCADE');
        $this->addSql('ALTER TABLE contest_inscription ADD CONSTRAINT FK_DCF210671CD0F0DE FOREIGN KEY (contest_id) REFERENCES contest (id) ON DELETE CASCADE');
        $this->addSql('ALTER TABLE contest_inscription ADD CONSTRAINT FK_DCF21067FB88E14F FOREIGN KEY (utilisateur_id) REFERENCES utilisateur (id) ON DELETE CASCADE');
        $this->addSql('ALTER TABLE contest_inscription ADD CONSTRAINT FK_DCF21067DC304035 FOREIGN KEY (salle_id) REFERENCES salle (id)');
        $this->addSql('ALTER TABLE contest_resultat ADD CONSTRAINT FK_D00E3EC11CD0F0DE FOREIGN KEY (contest_id) REFERENCES contest (id) ON DELETE CASCADE');
        $this->addSql('ALTER TABLE contest_resultat ADD CONSTRAINT FK_D00E3EC1FB88E14F FOREIGN KEY (utilisateur_id) REFERENCES utilisateur (id) ON DELETE CASCADE');
        $this->addSql('ALTER TABLE contest_resultat ADD CONSTRAINT FK_D00E3EC1F892AC88 FOREIGN KEY (ouverture_id) REFERENCES ouverture (id)');
        // propriete_id ajoutée nullable, puis renseignée pour les ouvertures existantes avant de passer NOT NULL
        $this->addSql('ALTER TABLE ouverture ADD style VARCHAR(50) DEFAULT NULL, ADD nom VARCHAR(50) DEFAULT NULL, ADD ouvreur VARCHAR(50) DEFAULT NULL, ADD propriete_id INT DEFAULT NULL, DROP proprietes');
        $this->addSql("INSERT INTO propriete (nom, couleur_hex) SELECT 'non renseignee', '#9e9e9e' FROM DUAL WHERE EXISTS (SELECT 1 FROM ouverture)");
        $this->addSql("UPDATE ouverture SET propriete_id = (SELECT id FROM propriete WHERE nom = 'non renseignee') WHERE propriete_id IS NULL");
        $this->addSql('ALTER TABLE ouverture MODIFY propriete_id INT NOT NULL');
        $this->addSql('ALTER TABLE ouverture ADD CONSTRAINT FK_43461EAB18566CAF FOREIGN KEY (propriete_id) REFERENCES propriete (id)');
        $this->addSql('CREATE INDEX IDX_43461EAB18566CAF ON ouverture (propriete_id)');
        $this->addSql('ALTER TABLE salle ADD plan VARCHAR(255) DEFAULT NULL');
        $this->addSql('ALTER TABLE utilisateur ADD statut VARCHAR(10) DEFAULT \'actif\' NOT NULL, ADD date_desinscription DATETIME DEFAULT NULL');
    }

    public function down(Schema $schema): void
    {
        // Ordre corrigé : la FK ouverture -> propriete est supprimée avant la table propriete
        $this->addSql('ALTER TABLE classement DROP FOREIGN KEY FK_55EE9D6DFB88E14F');
        $this->addSql('ALTER TABLE classement DROP FOREIGN KEY FK_55EE9D6DDC304035');
        $this->addSql('ALTER TABLE contest DROP FOREIGN KEY FK_1A95CB5FC29C013');
        $this->addSql('ALTER TABLE contest DROP FOREIGN KEY FK_1A95CB5841176F2');
        $this->addSql('ALTER TABLE contest_salle DROP FOREIGN KEY FK_42EA0E741CD0F0DE');
        $this->addSql('ALTER TABLE contest_salle DROP FOREIGN KEY FK_42EA0E74DC304035');
        $this->addSql('ALTER TABLE contest_ouverture DROP FOREIGN KEY FK_E116BABA1CD0F0DE');
        $this->addSql('ALTER TABLE contest_ouverture DROP FOREIGN KEY FK_E116BABAF892AC88');
        $this->addSql('ALTER TABLE contest_equipe DROP FOREIGN KEY FK_11F06F9F1CD0F0DE');
        $this->addSql('ALTER TABLE contest_equipe_membre DROP FOREIGN KEY FK_4F34C7576D861B89');
        $this->addSql('ALTER TABLE contest_equipe_membre DROP FOREIGN KEY FK_4F34C757FB88E14F');
        $this->addSql('ALTER TABLE contest_inscription DROP FOREIGN KEY FK_DCF210671CD0F0DE');
        $this->addSql('ALTER TABLE contest_inscription DROP FOREIGN KEY FK_DCF21067FB88E14F');
        $this->addSql('ALTER TABLE contest_inscription DROP FOREIGN KEY FK_DCF21067DC304035');
        $this->addSql('ALTER TABLE contest_resultat DROP FOREIGN KEY FK_D00E3EC11CD0F0DE');
        $this->addSql('ALTER TABLE contest_resultat DROP FOREIGN KEY FK_D00E3EC1FB88E14F');
        $this->addSql('ALTER TABLE contest_resultat DROP FOREIGN KEY FK_D00E3EC1F892AC88');
        $this->addSql('DROP TABLE classement');
        $this->addSql('DROP TABLE contest');
        $this->addSql('DROP TABLE contest_salle');
        $this->addSql('DROP TABLE contest_ouverture');
        $this->addSql('DROP TABLE contest_equipe');
        $this->addSql('DROP TABLE contest_equipe_membre');
        $this->addSql('DROP TABLE contest_inscription');
        $this->addSql('DROP TABLE contest_resultat');
        $this->addSql('ALTER TABLE ouverture DROP FOREIGN KEY FK_43461EAB18566CAF');
        $this->addSql('DROP INDEX IDX_43461EAB18566CAF ON ouverture');
        $this->addSql('ALTER TABLE ouverture ADD proprietes JSON DEFAULT NULL, DROP style, DROP nom, DROP ouvreur, DROP propriete_id');
        $this->addSql('DROP TABLE propriete');
        $this->addSql('ALTER TABLE salle DROP plan');
        $this->addSql('ALTER TABLE utilisateur DROP statut, DROP date_desinscription');
    }
}
