/// Texte du « Formulaire d'acceptation et d'utilisation — Module Finance
/// (Espace Parent) ». Le serveur en garde la même version
/// (`finance/contrat-finance-parent-v1.txt`) : modifier les deux ensemble.
library;

const int versionContratParent = 1;

const String titreContratParent = "Formulaire d’acceptation et d’utilisation";

const String sousTitreContratParent =
    'Module Finance — Application Educ-APP (Espace Parent)';

const String objetContratParent =
    'Le présent document a pour objet de formaliser l’accord du parent ou '
    'tuteur légal pour l’activation et l’utilisation du Module Finance sur '
    'l’application Educ-APP. Ce module permet notamment de :';

const List<String> usagesContratParent = [
  'Consulter l’échéancier des frais scolaires et les soldes restants en temps réel ;',
  'Recevoir des notifications et rappels relatifs aux paiements ;',
  'Effectuer ou déclarer des paiements (selon les moyens intégrés : mobile money, virement, espèces) ;',
  'Télécharger et archiver les reçus et factures numériques.',
];

const String introEngagementsContratParent =
    'En signant ce formulaire, je déclare accepter les conditions suivantes :';

const List<(String, String)> engagementsContratParent = [
  (
    'Confidentialité et sécurité',
    'Je m’engage à garder mes identifiants de connexion (mot de passe, code PIN) strictement confidentiels et à ne les partager avec aucune autre personne. Toute action effectuée depuis mon compte sera réputée faite par moi-même.',
  ),
  (
    'Exactitude des données',
    'Je m’engage à fournir des informations exactes et à signaler immédiatement à l’administration de l’école tout changement de numéro de téléphone ou d’adresse e-mail associé au compte.',
  ),
  (
    'Validation des paiements',
    'Je reconnais que tout paiement initié via le module n’est définitivement acquis qu’après confirmation électronique (reçu numérique généré par l’application ou validation de la comptabilité de l’école).',
  ),
  (
    'Notification d’anomalie',
    'En cas de perte de mon téléphone, d’accès suspect à mon compte ou d’erreur constatée sur mon relevé financier dans l’application, j’accepte d’en informer le service financier de l’établissement dans les plus brefs délais.',
  ),
  (
    'Protection des données',
    'L’établissement et l’éditeur d’Educ-APP s’engagent à utiliser les données personnelles et financières collectées uniquement dans le cadre de la gestion scolaire et administrative, conformément aux règles de confidentialité en vigueur.',
  ),
];

const String consentementActivation =
    'J’accepte d’activer et d’utiliser le module Finance de l’application Educ-APP pour le suivi et le règlement des frais scolaires.';

const String consentementNotifications =
    'J’accepte de recevoir les notifications, rappels d’échéance et reçus de paiement par voie électronique (via l’application, SMS ou e-mail).';

const String consentementConditions =
    'Je reconnais avoir lu et accepté les conditions d’utilisation mentionnées ci-dessus.';

const String noteContratParent =
    'Note : Ce formulaire est établi en deux exemplaires (un conservé par l’administration scolaire, un remis au parent).';
