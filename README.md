# MP2026 - Guide d'intégration Vercel + Supabase

Ce guide vous accompagne étape par étape pour configurer et déployer votre application Next.js avec Supabase sur Vercel.

## 🚀 Démarrage rapide

### 1. Cloner le repository
```bash
git clone <votre-repo-url>
cd mp2026
npm install
```

### 2. Configuration Supabase

#### Créer un projet Supabase
1. Allez sur [supabase.com](https://supabase.com)
2. Créez un nouveau projet
3. Notez votre `Project URL` et `anon public key`

#### Configuration des variables d'environnement
Créez un fichier `.env.local` à la racine du projet :

```bash
# Variables pour le développement local
NEXT_PUBLIC_SUPABASE_URL=votre_url_supabase
NEXT_PUBLIC_SUPABASE_ANON_KEY=votre_clé_anon

# Variables pour la base de test (préfixées avec TEST_)
TEST_SUPABASE_URL=votre_url_supabase_test
TEST_SUPABASE_ANON_KEY=votre_clé_anon_test
TEST_POSTGRES_URL_NON_POOLING=votre_url_postgres_test

# Variables pour la production (préfixées avec PROD_)
PROD_SUPABASE_URL=votre_url_supabase_prod
PROD_SUPABASE_ANON_KEY=votre_clé_anon_prod
PROD_POSTGRES_URL_NON_POOLING=votre_url_postgres_prod
```

### 3. Configuration Vercel

#### Déployer sur Vercel
1. Allez sur [vercel.com](https://vercel.com)
2. Importez votre repository GitHub
3. Configurez les variables d'environnement dans Vercel

#### Variables d'environnement Vercel
Dans votre projet Vercel, ajoutez ces variables :

**Variables publiques :**
- `NEXT_PUBLIC_SUPABASE_URL`
- `NEXT_PUBLIC_SUPABASE_ANON_KEY`

**Variables privées :**
- `TEST_SUPABASE_URL`
- `TEST_SUPABASE_ANON_KEY`
- `TEST_POSTGRES_URL_NON_POOLING`
- `PROD_SUPABASE_URL`
- `PROD_SUPABASE_ANON_KEY`
- `PROD_POSTGRES_URL_NON_POOLING`

### 4. Structure des branches et workflow

#### Branches principales
- `dev` : Développement et nouvelles fonctionnalités
- `test` : Tests et validation
- `main` : Production

#### Workflow de déploiement
1. **Développement** : Travaillez sur `dev`
2. **Test** : Créez une PR `dev → test`
3. **Production** : Créez une PR `test → main`

### 5. Configuration des workflows GitHub Actions

#### Workflow de test des migrations
- **Fichier** : `.github/workflows/migrate-dryrun.yml`
- **Déclencheur** : Pull Request `dev → test`
- **Action** : Dry-run des migrations sur la base de test

#### Workflow d'application des migrations
- **Fichier** : `.github/workflows/migrate-on-main.yml`
- **Déclencheur** : Merge de `test → main`
- **Action** : Application des migrations sur la production

### 6. Développement local

#### Lancer l'application
```bash
npm run dev
```

#### Tester avec Supabase
1. Assurez-vous que vos variables d'environnement sont configurées
2. L'application se connectera automatiquement à Supabase
3. Testez l'authentification et les fonctionnalités

#### Gestion des migrations de base de données
**⚠️ Important : Toutes les modifications dans Supabase doivent être scriptées dans des fichiers de migration !**

Utilisez le script `scripts/migrations.sh` pour gérer vos migrations :

```bash
# Créer une nouvelle migration
./scripts/migrations.sh new nom_de_la_migration

# Exécuter une migration sur la base de test
./scripts/migrations.sh run [fichier]

# Lister les migrations en cours
./scripts/migrations.sh list

# Supprimer une migration draft
./scripts/migrations.sh delete [fichier]
```

**Bonnes pratiques :**
- Créez toujours des migrations pour les changements de schéma
- Testez d'abord sur l'environnement de test
- Utilisez des noms descriptifs pour vos migrations
- Assurez-vous que vos migrations sont idempotentes

### 7. Déploiement

#### Déploiement automatique
- Chaque push sur `main` déclenche un déploiement Vercel
- Les migrations s'appliquent automatiquement via GitHub Actions

#### Déploiement manuel
```bash
# Build local
npm run build

# Déploiement Vercel
vercel --prod
```

### 8. Monitoring et maintenance

#### Vérifier les déploiements
- Dashboard Vercel pour les déploiements
- GitHub Actions pour les migrations
- Supabase Dashboard pour la base de données

#### Gestion des migrations
- Créez des migrations dans `supabase/migrations/`
- Utilisez le script `scripts/migrations.sh` pour la gestion
- Testez d'abord sur l'environnement de test avec `./scripts/migrations.sh run`
- Appliquez en production via le workflow automatisé GitHub Actions
- **Jamais de modifications manuelles directes sur Supabase en production !**

## 🔧 Configuration avancée

### Variables d'environnement conditionnelles
```typescript
// lib/supabase/env.ts
export const getSupabaseUrl = () => {
  if (process.env.NODE_ENV === 'production') {
    return process.env.PROD_SUPABASE_URL;
  }
  return process.env.TEST_SUPABASE_URL || process.env.NEXT_PUBLIC_SUPABASE_URL;
};
```

### Configuration multi-environnement
- **Développement** : Variables locales
- **Preview** : Variables de test
- **Production** : Variables de production

## 📚 Ressources utiles

- [Documentation Supabase](https://supabase.com/docs)
- [Documentation Vercel](https://vercel.com/docs)
- [Documentation Next.js](https://nextjs.org/docs)
- [GitHub Actions](https://docs.github.com/en/actions)

## 🆘 Support

En cas de problème :
1. Vérifiez vos variables d'environnement
2. Consultez les logs Vercel et GitHub Actions
3. Vérifiez la configuration Supabase
4. Consultez la documentation officielle

---

**Note** : Ce guide est spécifique à MP2026. Adaptez les configurations selon vos besoins.
