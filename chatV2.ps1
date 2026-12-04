# =====================================================================
#  Chat IRC (PowerShell) - version avec presence, logs et statut
# =====================================================================

# --- A MODIFIER SUR CHAQUE PC ---
$salon  = "#chat-tours-94827-secret"

# Liste de 10 mots (8 lettres max chacun, sans espace ni accent)
$mots = @("dino", "croco", "maso", "mega", "micro", "caca", "croque", "bite", "turbo", "raptor")

# 2 tirages independants : le meme mot peut sortir deux fois (ex: crococroco)
$pseudo = (Get-Random -InputObject $mots) + (Get-Random -InputObject $mots)
# --------------------------------

$serveur = "irc.libera.chat"
$port    = 6667

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# ---------- Etat global ----------
$script:pseudo       = ($pseudo -replace '[^\w\-\[\]\\`^{}|]', '')
$script:saisie       = ""
$script:actif        = $true      # la boucle principale tourne tant que c'est vrai
$script:enregistre   = $false     # recu le message 001 (connecte au serveur IRC)
$script:dansSalon    = $false     # recu la fin de liste des noms (366) = on est vraiment dans le salon
$script:utilisateurs = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
$script:writer       = $null

# ---------- Affichage ----------
function Show-Line([string]$texte, [string]$couleur = "Gray") {
    # Efface la ligne de saisie en cours, affiche le log, puis re-affiche la saisie
    $largeur = [Console]::WindowWidth
    Write-Host ("`r" + (" " * ($largeur - 1)) + "`r") -NoNewline
    $heure = Get-Date -Format "HH:mm:ss"
    Write-Host "[$heure] $texte" -ForegroundColor $couleur
    Write-Host -NoNewline "> $($script:saisie)"
}

function Update-Titre {
    $autres = @($script:utilisateurs | Where-Object { $_ -ne $script:pseudo }).Count
    if     (-not $script:enregistre) { $etat = "connexion au serveur..." }
    elseif (-not $script:dansSalon)  { $etat = "entree dans le salon..." }
    elseif ($autres -eq 0)           { $etat = "seul(e) - en attente d'un autre participant" }
    else                             { $etat = "$($autres + 1) connectes - PRET" }
    $Host.UI.RawUI.WindowTitle = "IRC $salon | $($script:pseudo) | $etat"
}

function Show-Statut {
    $autres = @($script:utilisateurs | Where-Object { $_ -ne $script:pseudo } | Sort-Object)
    if ($autres.Count -eq 0) {
        Show-Line "[i] Tu es seul(e) dans le salon. En attente d'un autre participant..." Yellow
    } else {
        Show-Line "[i] Dans le salon avec toi : $($autres -join ', ') -> VOUS POUVEZ DISCUTER !" Green
    }
    Update-Titre
}

function Send-Raw([string]$commande) {
    $script:writer.WriteLine($commande)
}

# ---------- Traitement d'une ligne IRC recue ----------
function Handle-Line([string]$ligne) {
    if ($ligne -notmatch '^(?::(?<pfx>\S+) )?(?<cmd>\S+)(?: (?<arg>.*))?$') { return }
    $pfx = $matches['pfx']
    $cmd = $matches['cmd']
    $arg = $matches['arg']
    $nick = if ($pfx) { ($pfx -split '!')[0] } else { "" }

    switch ($cmd) {

        "PING" { Send-Raw "PONG $arg" }
        "PONG" { }

        # 001 = le serveur nous accepte
        "001" {
            $script:enregistre = $true
            $script:utilisateurs.Clear()
            Show-Line "[OK] Connecte au serveur IRC en tant que '$($script:pseudo)'." Green
            Show-Line "[..] Entree dans le salon $salon ..." DarkGray
            Send-Raw "JOIN $salon"
            Update-Titre
        }

        # 433 = pseudo deja pris -> on en change automatiquement
        "433" {
            $script:pseudo = $script:pseudo + (Get-Random -Minimum 0 -Maximum 9)
            Show-Line "[!] Pseudo deja pris, nouvel essai avec '$($script:pseudo)'." Yellow
            Send-Raw "NICK $($script:pseudo)"
        }

        # 353 = liste des personnes presentes dans le salon
        "353" {
            if ($arg -match ' :(.*)$') {
                foreach ($n in ($matches[1] -split ' ' | Where-Object { $_ })) {
                    [void]$script:utilisateurs.Add($n.TrimStart('@', '+', '%', '&', '~'))
                }
            }
        }

        # 366 = fin de la liste -> on est officiellement dans le salon
        "366" {
            $script:dansSalon = $true
            Show-Line "[OK] Salon $salon rejoint." Green
            Show-Statut
        }

        "JOIN" {
            if ($nick -ieq $script:pseudo) { return }
            [void]$script:utilisateurs.Add($nick)
            Show-Line "[+] $nick vient de se connecter." Green
            Show-Statut
        }

        "PART" {
            if ($nick -ieq $script:pseudo) { return }
            [void]$script:utilisateurs.Remove($nick)
            Show-Line "[-] $nick a quitte le salon." Yellow
            Show-Statut
        }

        "QUIT" {
            if ($nick -ieq $script:pseudo) { return }
            if ($script:utilisateurs.Remove($nick)) {
                Show-Line "[-] $nick s'est deconnecte." Yellow
                Show-Statut
            }
        }

        "KICK" {
            if ($arg -match '^\S+ (?<v>\S+)') {
                $victime = $matches['v']
                [void]$script:utilisateurs.Remove($victime)
                Show-Line "[!] $victime a ete expulse du salon par $nick." Red
                Show-Statut
            }
        }

        "NICK" {
            $nouveau = $arg.TrimStart(':')
            if ($script:utilisateurs.Remove($nick)) { [void]$script:utilisateurs.Add($nouveau) }
            if ($nick -ieq $script:pseudo) { $script:pseudo = $nouveau }
            Show-Line "[~] $nick s'appelle maintenant $nouveau." DarkGray
            Update-Titre
        }

        "PRIVMSG" {
            if ($arg -match '^(?<cible>\S+) :(?<txt>.*)$') {
                $cible = $matches['cible']
                $txt   = $matches['txt']
                if ($txt -match '^\x01ACTION (.*)\x01$') {
                    Show-Line "* $nick $($matches[1])" Magenta
                }
                elseif ($txt -match '^\x01') { return }   # autres requetes CTCP ignorees
                elseif ($cible -ieq $salon) {
                    Show-Line "[$nick] : $txt" Cyan
                }
                else {
                    Show-Line "[$nick -> moi (prive)] : $txt" Magenta
                }
            }
        }

        "ERROR" {
            Show-Line "[X] Le serveur a ferme la connexion : $arg" Red
            $script:actif = $false
        }

        default {
            # Erreurs numeriques (4xx / 5xx) : impossible de rejoindre le salon, etc.
            if ($cmd -match '^[45]\d\d$') {
                Show-Line "[X] Erreur serveur $cmd : $arg" Red
            }
        }
    }
}

# =====================================================================
#  Programme principal
# =====================================================================
Clear-Host
Write-Host "=== Chat IRC $salon ===" -ForegroundColor Green
Write-Host "Commandes : /who (qui est la ?)  /help  /quit (ou 'exit')`n" -ForegroundColor DarkGray

$tcp = $null
try {
    Write-Host "[$(Get-Date -Format HH:mm:ss)] [..] Connexion TCP a ${serveur}:${port} ..." -ForegroundColor DarkGray
    $tcp    = New-Object System.Net.Sockets.TcpClient($serveur, $port)
    $stream = $tcp.GetStream()
    $script:writer = New-Object System.IO.StreamWriter($stream, (New-Object System.Text.UTF8Encoding($false)))
    $script:writer.AutoFlush = $true
    Write-Host "[$(Get-Date -Format HH:mm:ss)] [OK] Connexion TCP etablie." -ForegroundColor Green

    Write-Host "[$(Get-Date -Format HH:mm:ss)] [..] Enregistrement du pseudo '$($script:pseudo)' ..." -ForegroundColor DarkGray
    Send-Raw "NICK $($script:pseudo)"
    Send-Raw "USER $($script:pseudo) 0 * :$($script:pseudo)"
    # Le JOIN est envoye quand le serveur repond 001 (voir Handle-Line)

    Update-Titre
    Write-Host -NoNewline "> "

    $decodeur       = [System.Text.Encoding]::UTF8.GetDecoder()
    $octets         = New-Object byte[] 4096
    $caracteres     = New-Object char[] 4096
    $tampon         = ""
    $debut          = Get-Date
    $derniereRecep  = Get-Date
    $dernierPing    = Get-Date

    while ($script:actif) {

        # 1. Lecture reseau (avec tampon : une ligne incomplete ne bloque plus)
        while ($stream.DataAvailable) {
            $n = $stream.Read($octets, 0, $octets.Length)
            if ($n -le 0) { $script:actif = $false; break }
            $nc = $decodeur.GetChars($octets, 0, $n, $caracteres, 0)
            $tampon += [string]::new($caracteres, 0, $nc)
            $derniereRecep = Get-Date
        }
        while (($i = $tampon.IndexOf("`n")) -ge 0) {
            $ligne  = $tampon.Substring(0, $i).TrimEnd("`r")
            $tampon = $tampon.Substring($i + 1)
            if ($ligne) { Handle-Line $ligne }
        }

        # 2. Detection de connexion perdue
        if ($tcp.Client.Poll(0, [System.Net.Sockets.SelectMode]::SelectRead) -and $tcp.Client.Available -eq 0) {
            Show-Line "[X] Connexion perdue (le serveur a coupe)." Red
            break
        }
        $maintenant = Get-Date
        if (($maintenant - $dernierPing).TotalSeconds -ge 60) {
            Send-Raw "PING :keepalive"
            $dernierPing = $maintenant
        }
        if (($maintenant - $derniereRecep).TotalSeconds -ge 240) {
            Show-Line "[X] Plus aucune reponse du serveur depuis 4 min : connexion perdue." Red
            break
        }
        if (-not $script:enregistre -and ($maintenant - $debut).TotalSeconds -ge 30) {
            Show-Line "[!] Toujours pas accepte par le serveur apres 30 s... verifie ta connexion." Yellow
            $debut = $maintenant
        }

        # 3. Saisie clavier
        while ([Console]::KeyAvailable) {
            $touche = [Console]::ReadKey($true)
            if ($touche.Key -eq "Enter") {
                $texte = $script:saisie
                $script:saisie = ""
                Write-Host ("`r" + (" " * ([Console]::WindowWidth - 1)) + "`r") -NoNewline

                switch -Regex ($texte) {
                    '^(exit|/quit)$' {
                        Send-Raw "QUIT :Bye"
                        $script:actif = $false
                    }
                    '^/who$'  { Show-Statut }
                    '^/help$' { Show-Line "Commandes : /who  /me <action>  /quit (ou exit)" DarkGray }
                    '^/me (.+)$' {
                        if ($script:dansSalon) {
                            Send-Raw "PRIVMSG $salon :`x01ACTION $($matches[1])`x01"
                            Show-Line "* $($script:pseudo) $($matches[1])" Magenta
                        }
                    }
                    '^\s*$' { Write-Host -NoNewline "> " }
                    default {
                        if (-not $script:dansSalon) {
                            Show-Line "[!] Pas encore dans le salon, message NON envoye." Yellow
                        } else {
                            Send-Raw "PRIVMSG $salon :$texte"
                            $autres = @($script:utilisateurs | Where-Object { $_ -ne $script:pseudo }).Count
                            $note = if ($autres -eq 0) { "  (personne d'autre n'est la pour le lire)" } else { "" }
                            Show-Line "[moi] : $texte$note" Green
                        }
                    }
                }
            }
            elseif ($touche.Key -eq "Backspace" -and $script:saisie.Length -gt 0) {
                $script:saisie = $script:saisie.Substring(0, $script:saisie.Length - 1)
                Write-Host -NoNewline "`b `b"
            }
            elseif ([int]$touche.KeyChar -ge 32) {
                $script:saisie += $touche.KeyChar
                Write-Host -NoNewline $touche.KeyChar
            }
        }

        Start-Sleep -Milliseconds 20
    }
}
catch {
    Write-Host "`n[Erreur] $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "(port 6667 bloque par le pare-feu ? pas d'internet ?)" -ForegroundColor DarkGray
}
finally {
    if ($tcp) { try { $tcp.Close() } catch { } }
    Write-Host "`n[$(Get-Date -Format HH:mm:ss)] Deconnecte." -ForegroundColor DarkGray
}
