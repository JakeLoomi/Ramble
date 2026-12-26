<h1 align="center"><img src="../assets/logo.svg" height="72" alt="Ramble"></h1>

<p align="center">
  <a href="../LICENSE"><img src="https://img.shields.io/github/license/JakeLoomi/Ramble?style=flat" alt="Licence"></a>
  <img src="https://img.shields.io/badge/platform-Windows%20%7C%20Mac-lightgrey?style=flat" alt="Plateformes : Windows et Mac">
  <a href="https://github.com/JakeLoomi/Ramble/releases/latest"><img src="https://img.shields.io/github/v/release/JakeLoomi/Ramble?style=flat&sort=semver" alt="Dernière version"></a>
  <a href="https://github.com/JakeLoomi/Ramble/releases"><img src="https://img.shields.io/github/downloads/JakeLoomi/Ramble/total?style=flat" alt="Téléchargements"></a>
</p>

<p align="center">
  <a href="../README.md">English</a> &middot;
  <a href="README.es.md">Español</a> &middot;
  <b>Français</b> &middot;
  <a href="README.de.md">Deutsch</a> &middot;
  <a href="README.pt.md">Português</a>
</p>

<p align="center">
  Dictée gratuite et open source pour Windows et Mac.<br>
  Transforme des idées en vrac en texte propre, dans n'importe quelle appli.
</p>

<p align="center">
  <a href="https://github.com/JakeLoomi/Ramble/releases/latest/download/Ramble.exe">Télécharger</a> &middot;
  <a href="../CHANGELOG.md">Nouveautés</a> &middot;
  <a href="https://github.com/JakeLoomi/Ramble/issues">Tickets</a>
</p>

---

Ramble transforme ta voix en texte propre dans n'importe quelle appli. Appuie sur un raccourci, parle, et tes mots apparaissent au curseur, sans les « euh » ni les changements d'avis. Choisis entre un texte mis au propre et le mot à mot. Il fonctionne avec ta propre clé Groq gratuite, sans compte chez nous, sans abonnement et sans télémétrie, et il est entièrement open source.

## Télécharger

Colle ceci dans **PowerShell** pour installer Ramble ou le mettre à jour :

```powershell
irm https://raw.githubusercontent.com/JakeLoomi/Ramble/main/install.ps1 | iex
```

Ou ouvre toi-même [`Ramble.exe`](https://github.com/JakeLoomi/Ramble/releases/latest/download/Ramble.exe). Si Windows signale qu'il n'est pas signé, choisis **Informations complémentaires**, puis **Exécuter quand même**.

Il te faut Windows 10 ou 11 en 64 bits, un micro et une clé [Groq](https://groq.com) gratuite. La configuration t'explique comment l'obtenir.

**Mac :** télécharge [`Ramble-Mac.zip`](https://github.com/JakeLoomi/Ramble/releases/latest/download/Ramble-Mac.zip), ouvre-le et déplace Ramble dans Applications. Il te faut macOS 15 ou plus récent. La première ouverture et les raccourcis sont expliqués dans le [guide Mac](../mac/README.md) (en anglais).

## Fonctionnalités

- **Mode Ramble :** transforme des idées en vrac en texte structuré (Ctrl + Win)
- **Mode Mot à mot :** écrit exactement ce que tu dis, sans les « euh », en anglais (Alt + Win)
- **Mode Traduire :** parle dans une langue et écris dans une autre, parmi une trentaine (Ctrl + Alt + T)
- **Styles :** mis en page tel quel, ou en e-mail, message, prompt IA ou notes. Appuie sur Tab en parlant pour changer
- **Tons :** aucun, qui garde ta façon de le dire, ou professionnel, amical ou concis, dans tous les styles. Appuie sur Maj + Tab pour changer
- **Longs enregistrements :** parle jusqu'à une heure, sauvegardé toutes les 10 minutes
- **Historique :** recopie tout ce que tu as déjà dicté
- **Dictionnaire :** les noms et les termes écrits comme toi
- **Raccourcis personnalisés :** change-les tous dans Réglages, sous Raccourcis
- **Ta langue :** l'appli en English, Español, Français, Deutsch ou Português
- **Commandes rapides :** Esc annule, et Ctrl + Alt + R ouvre Ramble

## Limites gratuites

| | Gratuit avec ta propre clé Groq |
| --- | --- |
| Chaque heure | 1 heure de parole |
| Chaque jour | 4 heures de parole, 200 enregistrements, 300 mises au propre par IA |

Chaque tranche de 10 minutes d'un long enregistrement compte pour un. La page **Limites** montre ce qu'il te reste. [C'est Groq qui fixe ces limites](https://console.groq.com/docs/rate-limits) et elles peuvent changer.

### Comparaison avec les autres offres gratuites

| Offre gratuite | Ramble | Wispr Flow | Typeless |
| --- | --- | --- | --- |
| Mots par semaine | Environ 40 000 | [5 000 sur ordinateur](https://docs.wisprflow.ai/articles/4760791189), avec un avertissement dès 2 000 | [Non publié](https://www.typeless.com/pricing), [2 000 selon un autre site](https://www.getvoibe.com/resources/typeless-pricing/) |
| Mots illimités | Non proposé | [Dès 12 $ par mois](https://wisprflow.ai/pricing) | [Dès 12 $ par mois](https://www.typeless.com/pricing) |
| Fonctionne sur | Windows, Mac | Ordinateurs et téléphones | Ordinateurs et téléphones |
| Open source | Oui | Non | Non |

Le chiffre de Ramble est notre estimation : 200 enregistrements par jour d'environ 30 mots. Le tien variera, et des enregistrements plus longs donnent plus de mots. Groq compte par jour, donc ce que tu n'utilises pas n'est pas reporté. Prix pour un paiement annuel. Vérifié le 25 décembre 2026 ; tout cela peut changer.

## Confidentialité

- Ramble n'écoute que pendant la dictée.
- Ton audio, son texte et les mots de ton dictionnaire vont à [Groq](https://console.groq.com/docs/your-data), et nulle part ailleurs.
- Ta clé et ton historique restent sur ton ordinateur, chiffrés. Les réglages, les compteurs d'utilisation et ton dictionnaire sont en texte brut.
- Une fois par jour, Ramble demande à GitHub le numéro de la dernière version, sans clé ni identifiant. Tu peux désactiver **Rechercher les mises à jour** dans les Réglages.
- Les enregistrements sont supprimés une fois transcrits. Si l'un échoue, il est gardé sans chiffrement pour que tu puisses le récupérer depuis l'icône près de l'horloge.

## Compiler

```powershell
git clone https://github.com/JakeLoomi/Ramble.git
cd Ramble
.\build.bat
```

Il n'y a rien à installer : on utilise le compilateur fourni avec Windows.

## Contribuer

Fais un fork, crée une branche et ouvre une pull request. Voir [CONTRIBUTING.md](../CONTRIBUTING.md) (en anglais).

## Licence

[MIT](../LICENSE). Aucun lien avec Groq, Wispr Flow ou Typeless.

## Remerciements

- [OpenAI Whisper](https://github.com/openai/whisper), [Qwen](https://github.com/QwenLM) et [GPT-OSS](https://github.com/openai/gpt-oss) : les modèles qui transcrivent et mettent tes mots au propre
- [Groq](https://groq.com) : les fait tourner gratuitement
- [Geom](https://github.com/ThanosPoulakidas/Geom) : la police du logo
