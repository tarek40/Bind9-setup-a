#!/bin/bash
# ============================================================
#  BIND9 DNS Server - Interactive Setup Script
#  Ubuntu 24.04 LTS
#  Author: Abdelouahab Djoudi — info@djoudi.net — github.com/Djoudi
#  Version: 2.0
# ============================================================

# ─── Colors & Styles ────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
WHITE='\033[1;37m'
BOLD='\033[1m'
DIM='\033[2m'
NC='\033[0m' # No Color

# ─── Global Variables ────────────────────────────────────────
LOG_FILE="/var/log/bind9_setup.log"
BIND_DIR="/etc/bind"
ZONES_DIR="/etc/bind/zones"
NAMED_CONF="$BIND_DIR/named.conf"
NAMED_OPTIONS="$BIND_DIR/named.conf.options"
NAMED_LOCAL="$BIND_DIR/named.conf.local"
DOMAINS=()
DOMAIN_IPS=()
DOMAIN_TYPES=()
DNS_FORWARDERS=("8.8.8.8" "8.8.4.4")
SERVER_IP=""
REVERSE_ZONES=()
SERIAL=$(date +%Y%m%d01)

# ─── Logging ────────────────────────────────────────────────
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG_FILE" 2>/dev/null
}

# ─── UI Functions ───────────────────────────────────────────
print_banner() {
    clear
    echo -e "${CYAN}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║                                                              ║"
    echo "║        🌐  BIND9 DNS Server - Interactive Setup  🌐         ║"
    echo "║                    Ubuntu 24.04 LTS                         ║"
    echo "║                                                              ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    echo -e "${DIM}  Logs: $LOG_FILE${NC}"
    echo ""
}

print_step() {
    echo ""
    echo -e "${BOLD}${BLUE}┌─────────────────────────────────────────┐${NC}"
    echo -e "${BOLD}${BLUE}│  $1${NC}"
    echo -e "${BOLD}${BLUE}└─────────────────────────────────────────┘${NC}"
    echo ""
}

print_success() {
    echo -e "  ${GREEN}✔  $1${NC}"
    log "SUCCESS: $1"
}

print_error() {
    echo -e "  ${RED}✘  $1${NC}"
    log "ERROR: $1"
}

print_warning() {
    echo -e "  ${YELLOW}⚠  $1${NC}"
    log "WARNING: $1"
}

print_info() {
    echo -e "  ${CYAN}ℹ  $1${NC}"
}

prompt() {
    echo -ne "  ${WHITE}▶  $1: ${NC}"
}

confirm() {
    local msg="$1"
    local default="${2:-y}"
    if [[ "$default" == "y" ]]; then
        echo -ne "  ${YELLOW}?  $msg [Y/n]: ${NC}"
    else
        echo -ne "  ${YELLOW}?  $msg [y/N]: ${NC}"
    fi
    read -r answer
    answer="${answer:-$default}"
    [[ "$answer" =~ ^[Yy]$ ]]
}

press_enter() {
    echo ""
    echo -ne "  ${DIM}Press [Enter] to continue...${NC}"
    read -r
}

print_divider() {
    echo -e "  ${DIM}──────────────────────────────────────────────────${NC}"
}

# ─── Validation Functions ────────────────────────────────────

# Validate an IPv4 address (4 octets, each 0-255)
validate_ip() {
    local ip="$1"
    if [[ "$ip" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
        IFS='.' read -ra parts <<< "$ip"
        for part in "${parts[@]}"; do
            [[ "$part" -gt 255 ]] && return 1
        done
        return 0
    fi
    return 1
}

# Validate a fully qualified domain name
validate_domain() {
    local domain="$1"
    if [[ "$domain" =~ ^[a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?(\.[a-zA-Z]{2,})+$ ]]; then
        return 0
    fi
    return 1
}

# Validate a single hostname label (no dots)
validate_hostname() {
    local name="$1"
    if [[ "$name" =~ ^[a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?$ ]]; then
        return 0
    fi
    return 1
}

# Auto-detect the server's primary outbound IP address
get_server_ip() {
    local detected_ip
    detected_ip=$(ip route get 8.8.8.8 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") print $(i+1)}')
    if [[ -z "$detected_ip" ]]; then
        detected_ip=$(hostname -I 2>/dev/null | awk '{print $1}')
    fi
    echo "$detected_ip"
}

# Build the in-addr.arpa reverse zone name from a given IP
get_reverse_zone() {
    local ip="$1"
    IFS='.' read -ra parts <<< "$ip"
    echo "${parts[2]}.${parts[1]}.${parts[0]}.in-addr.arpa"
}

# Extract the last octet of an IP address (used for PTR records)
get_reverse_octet() {
    local ip="$1"
    IFS='.' read -ra parts <<< "$ip"
    echo "${parts[3]}"
}

# ─── Prerequisite Checks ─────────────────────────────────────

# Ensure the script is running as root
check_root() {
    if [[ "$EUID" -ne 0 ]]; then
        print_error "This script must be run as root."
        print_info "Use: sudo bash $0"
        exit 1
    fi
}

# Warn if the OS is not Ubuntu
check_ubuntu() {
    if ! grep -qi "ubuntu" /etc/os-release 2>/dev/null; then
        print_warning "This script is designed for Ubuntu. It may not work correctly on other distributions."
        confirm "Do you want to continue anyway?" "n" || exit 1
    fi
}

# ─── Installation ────────────────────────────────────────────
install_bind9() {
    print_step "Step 1: Installing BIND9"

    # Update the package list before installing
    print_info "Updating package list..."
    apt-get update -qq >> "$LOG_FILE" 2>&1
    if [[ $? -ne 0 ]]; then
        print_error "Failed to update package list."
        exit 1
    fi
    print_success "Package list updated."

    # Install BIND9 along with utilities and documentation
    print_info "Installing BIND9 and helper packages..."
    apt-get install -y bind9 bind9utils bind9-doc dnsutils >> "$LOG_FILE" 2>&1
    if [[ $? -ne 0 ]]; then
        print_error "BIND9 installation failed."
        exit 1
    fi
    print_success "BIND9 installed successfully."

    # Display the installed version
    local bind_version
    bind_version=$(named -v 2>&1 | head -1)
    print_info "Installed version: $bind_version"

    # Create the zones directory and set correct ownership
    mkdir -p "$ZONES_DIR"
    chown bind:bind "$ZONES_DIR"
    print_success "Zones directory created: $ZONES_DIR"
}

# ─── Interactive Server Configuration ────────────────────────
configure_server_settings() {
    print_step "Step 2: Server Settings"

    # Try to detect the server IP automatically
    local detected_ip
    detected_ip=$(get_server_ip)

    if [[ -n "$detected_ip" ]]; then
        print_info "Server IP auto-detected: ${CYAN}$detected_ip${NC}"
        if confirm "Use this IP ($detected_ip)?"; then
            SERVER_IP="$detected_ip"
        fi
    fi

    # If auto-detection failed or user declined, ask manually
    if [[ -z "$SERVER_IP" ]]; then
        while true; do
            prompt "Enter the server's primary IP address"
            read -r SERVER_IP
            if validate_ip "$SERVER_IP"; then
                print_success "Server IP accepted: $SERVER_IP"
                break
            else
                print_error "Invalid IP address. Please try again."
            fi
        done
    fi

    echo ""
    print_divider
    echo ""

    # Show current forwarders and optionally change them
    print_info "Current DNS Forwarders: ${CYAN}${DNS_FORWARDERS[*]}${NC}"
    if confirm "Do you want to change the DNS Forwarders?" "n"; then
        DNS_FORWARDERS=()
        echo ""
        print_info "Enter forwarder IP addresses one by one (press Enter with no input to finish)."
        while true; do
            prompt "Forwarder IP (or Enter to finish)"
            read -r fwd_ip
            [[ -z "$fwd_ip" ]] && break
            if validate_ip "$fwd_ip"; then
                DNS_FORWARDERS+=("$fwd_ip")
                print_success "Added: $fwd_ip"
            else
                print_error "Invalid IP address."
            fi
        done
        # Fall back to Google DNS if no forwarders were entered
        if [[ ${#DNS_FORWARDERS[@]} -eq 0 ]]; then
            DNS_FORWARDERS=("8.8.8.8" "8.8.4.4")
            print_warning "No forwarders entered. Falling back to Google DNS (8.8.8.8 / 8.8.4.4)."
        fi
    fi
}

# ─── Domain Management ───────────────────────────────────────
add_domains_interactive() {
    print_step "Step 3: Add Domains"

    print_info "A DNS zone will be created for each domain you specify."
    print_info "Each domain requires: a name, a primary IP, and a zone type."
    echo ""

    local domain_count=0

    while true; do
        domain_count=$((domain_count + 1))
        echo ""
        echo -e "  ${MAGENTA}══ Domain #$domain_count ══${NC}"
        echo ""

        # Prompt for the domain name and normalize input
        local domain=""
        while true; do
            prompt "Domain name (e.g. example.com)"
            read -r domain
            # Lowercase and strip leading www.
            domain=$(echo "$domain" | tr '[:upper:]' '[:lower:]' | sed 's/^www\.//')
            if validate_domain "$domain"; then
                # Check for duplicate entries
                local is_dup=false
                for d in "${DOMAINS[@]}"; do
                    [[ "$d" == "$domain" ]] && is_dup=true && break
                done
                if $is_dup; then
                    print_error "Domain '$domain' has already been added."
                else
                    print_success "Domain name: $domain"
                    break
                fi
            else
                print_error "Invalid domain name. Example: example.com or sub.example.com"
            fi
        done

        # Prompt for the primary IP address of the domain
        local domain_ip=""
        while true; do
            prompt "Primary IP for $domain (press Enter to use $SERVER_IP)"
            read -r domain_ip
            domain_ip="${domain_ip:-$SERVER_IP}"
            if validate_ip "$domain_ip"; then
                print_success "Domain IP: $domain_ip"
                break
            else
                print_error "Invalid IP address."
            fi
        done

        # Select zone type
        local zone_type="master"
        echo ""
        echo -e "  ${WHITE}Zone Type:${NC}"
        echo -e "    ${CYAN}1)${NC} Master (Primary)  — authoritative source  ${GREEN}[default]${NC}"
        echo -e "    ${CYAN}2)${NC} Slave (Secondary) — replicates from master"
        echo -e "    ${CYAN}3)${NC} Forward           — forwards queries only"
        prompt "Select zone type [1]"
        read -r zone_choice
        case "${zone_choice:-1}" in
            2) zone_type="slave" ;;
            3) zone_type="forward" ;;
            *) zone_type="master" ;;
        esac
        print_success "Zone type: $zone_type"

        # Store domain details in global arrays
        DOMAINS+=("$domain")
        DOMAIN_IPS+=("$domain_ip")
        DOMAIN_TYPES+=("$zone_type")

        # Register the reverse zone for this IP if not already tracked
        local rev_zone
        rev_zone=$(get_reverse_zone "$domain_ip")
        local found=false
        for rz in "${REVERSE_ZONES[@]}"; do
            [[ "$rz" == "$rev_zone" ]] && found=true && break
        done
        $found || REVERSE_ZONES+=("$rev_zone|$domain_ip")

        echo ""
        print_divider
        echo ""
        echo -e "  ${GREEN}✔  Domain added: ${BOLD}$domain${NC} → $domain_ip ($zone_type)"
        echo ""

        # Display all domains added so far
        if [[ ${#DOMAINS[@]} -gt 0 ]]; then
            echo -e "  ${WHITE}Domains added so far:${NC}"
            for i in "${!DOMAINS[@]}"; do
                echo -e "    ${CYAN}$((i+1)).${NC} ${DOMAINS[$i]} → ${DOMAIN_IPS[$i]} (${DOMAIN_TYPES[$i]})"
            done
        fi

        echo ""
        if ! confirm "Add another domain?"; then
            break
        fi
    done

    # At least one domain is required to proceed
    if [[ ${#DOMAINS[@]} -eq 0 ]]; then
        print_error "No domain was added. At least one domain is required."
        exit 1
    fi

    echo ""
    print_success "${#DOMAINS[@]} domain(s) added."
}

# ─── Additional DNS Records ───────────────────────────────────
add_extra_records() {
    print_step "Step 4: Additional DNS Records (optional)"

    declare -gA EXTRA_RECORDS

    for i in "${!DOMAINS[@]}"; do
        local domain="${DOMAINS[$i]}"
        local domain_ip="${DOMAIN_IPS[$i]}"

        echo ""
        echo -e "  ${MAGENTA}── Extra records for: ${BOLD}$domain${NC}"
        echo ""
        echo -e "  ${WHITE}Records added automatically by default:${NC}"
        echo -e "    ${CYAN}@${NC}        A     → $domain_ip"
        echo -e "    ${CYAN}www${NC}      A     → $domain_ip"
        echo -e "    ${CYAN}mail${NC}     A     → $domain_ip"
        echo -e "    ${CYAN}@${NC}        MX 10 → mail.$domain"
        echo -e "    ${CYAN}@${NC}        NS    → ns1.$domain"
        echo ""

        local extra_for_domain=""

        if confirm "Add custom records for $domain?" "n"; then
            echo ""
            print_info "Supported record types: A, AAAA, CNAME, MX, TXT, NS, SRV"
            print_info "Press Enter with no input to stop."
            echo ""

            while true; do
                local rec_name rec_type rec_value rec_priority

                prompt "Record name (e.g. ftp, mail2, @)"
                read -r rec_name
                [[ -z "$rec_name" ]] && break

                prompt "Record type (A / AAAA / CNAME / MX / TXT / NS)"
                read -r rec_type
                rec_type=$(echo "$rec_type" | tr '[:lower:]' '[:upper:]')

                case "$rec_type" in
                    MX)
                        prompt "Priority (e.g. 10)"
                        read -r rec_priority
                        rec_priority="${rec_priority:-10}"
                        prompt "Value (e.g. mail.example.com)"
                        read -r rec_value
                        extra_for_domain+="$rec_name|MX|$rec_priority $rec_value\n"
                        ;;
                    A|AAAA)
                        prompt "IP address"
                        read -r rec_value
                        if validate_ip "$rec_value"; then
                            extra_for_domain+="$rec_name|$rec_type|$rec_value\n"
                        else
                            print_error "Invalid IP address."
                            continue
                        fi
                        ;;
                    CNAME)
                        prompt "Points to (e.g. example.com.)"
                        read -r rec_value
                        # Ensure the target ends with a trailing dot
                        [[ "$rec_value" != *"." ]] && rec_value="$rec_value."
                        extra_for_domain+="$rec_name|CNAME|$rec_value\n"
                        ;;
                    TXT)
                        prompt "Record value (e.g. v=spf1 ip4:x.x.x.x ~all)"
                        read -r rec_value
                        extra_for_domain+="$rec_name|TXT|\"$rec_value\"\n"
                        ;;
                    NS)
                        prompt "Nameserver address (e.g. ns2.example.com.)"
                        read -r rec_value
                        [[ "$rec_value" != *"." ]] && rec_value="$rec_value."
                        extra_for_domain+="$rec_name|NS|$rec_value\n"
                        ;;
                    *)
                        print_error "Unsupported record type."
                        continue
                        ;;
                esac

                print_success "Record added: $rec_name $rec_type"

                confirm "Add another record for $domain?" "n" || break
            done
        fi

        # Store extra records keyed by domain name
        EXTRA_RECORDS["$domain"]="$extra_for_domain"
    done
}

# ─── Generate Configuration Files ───────────────────────────

# Write named.conf.options with ACL, forwarders, and performance settings
generate_named_conf_options() {
    print_info "Generating named.conf.options..."

    # Build the forwarders block from the array
    local fwd_block=""
    for fwd in "${DNS_FORWARDERS[@]}"; do
        fwd_block+="        $fwd;
"
    done

    cat > "$NAMED_OPTIONS" << EOF
// named.conf.options - Generated by bind9_setup.sh
// Date: $(date)

acl "trusted" {
        localhost;
        localnets;
        $SERVER_IP;
};

options {
        directory "/var/cache/bind";

        // Forwarders
        forwarders {
$fwd_block        };
        forward only;

        // Security
        dnssec-validation auto;
        auth-nxdomain no;

        // Listen on all interfaces
        listen-on { any; };
        listen-on-v6 { any; };

        // Allow queries from trusted hosts
        allow-query { trusted; any; };
        allow-recursion { trusted; };

        // Disable zone transfers by default
        allow-transfer { none; };

        // Performance
        recursive-clients 1000;
        max-cache-size 256m;

        // Logging
        querylog yes;
};
EOF

    print_success "Created: $NAMED_OPTIONS"
}

# Write named.conf.local with forward and reverse zone declarations
generate_named_conf_local() {
    print_info "Generating named.conf.local..."

    cat > "$NAMED_LOCAL" << EOF
// named.conf.local - Generated by bind9_setup.sh
// Date: $(date)
// Domains: ${#DOMAINS[@]}

EOF

    # Declare each forward zone
    for i in "${!DOMAINS[@]}"; do
        local domain="${DOMAINS[$i]}"
        local zone_type="${DOMAIN_TYPES[$i]}"
        local zone_file="$ZONES_DIR/db.$domain"

        cat >> "$NAMED_LOCAL" << EOF
// Zone: $domain ($zone_type)
zone "$domain" {
        type $zone_type;
        file "$zone_file";
        allow-update { none; };
        allow-transfer { none; };
        notify yes;
};

EOF
    done

    # Declare reverse zones (deduplicated)
    echo "// Reverse Zones" >> "$NAMED_LOCAL"
    declare -A ADDED_REV_ZONES
    for rz_entry in "${REVERSE_ZONES[@]}"; do
        local rev_zone="${rz_entry%%|*}"
        local rev_ip="${rz_entry##*|}"
        # Use first octet as part of the filename
        local rev_file="$ZONES_DIR/db.${rev_zone%%.*}"

        if [[ -z "${ADDED_REV_ZONES[$rev_zone]+x}" ]]; then
            ADDED_REV_ZONES["$rev_zone"]=1
            cat >> "$NAMED_LOCAL" << EOF

zone "$rev_zone" {
        type master;
        file "$ZONES_DIR/db.rev.${rev_ip%.*}";
        allow-update { none; };
};
EOF
        fi
    done

    print_success "Created: $NAMED_LOCAL"
}

# Generate the zone file for a single forward domain
generate_zone_file() {
    local domain="$1"
    local ip="$2"
    local zone_file="$ZONES_DIR/db.$domain"
    local extra_records="${EXTRA_RECORDS[$domain]:-}"

    # Build the additional records section from stored input
    local extra_section=""
    if [[ -n "$extra_records" ]]; then
        while IFS='|' read -r rec_name rec_type rec_value; do
            [[ -z "$rec_name" ]] && continue
            local padding
            padding=$(printf "%-24s" "$rec_name")
            extra_section+="$padding IN    $rec_type    $rec_value
"
        done < <(echo -e "$extra_records")
    fi

    cat > "$zone_file" << EOF
; Zone file for $domain
; Generated by bind9_setup.sh on $(date)
; Serial: $SERIAL

\$TTL    86400
\$ORIGIN $domain.

@       IN      SOA     ns1.$domain. admin.$domain. (
                        $SERIAL     ; Serial
                        3600        ; Refresh (1 hour)
                        1800        ; Retry (30 min)
                        604800      ; Expire (1 week)
                        86400       ; Minimum TTL (1 day)
                        )

; Name Servers
@                       IN      NS      ns1.$domain.
@                       IN      NS      ns2.$domain.

; A Records - Name Servers
ns1                     IN      A       $ip
ns2                     IN      A       $ip

; A Records - Main
@                       IN      A       $ip
www                     IN      A       $ip
mail                    IN      A       $ip
ftp                     IN      A       $ip

; MX Records
@                       IN      MX      10      mail.$domain.

; SPF Record
@                       IN      TXT     "v=spf1 ip4:$ip mx a ~all"

; DMARC Record
_dmarc                  IN      TXT     "v=DMARC1; p=none; rua=mailto:admin@$domain"

$extra_section
EOF

    chown bind:bind "$zone_file"
    chmod 644 "$zone_file"
    print_success "Zone file created: $zone_file"
}

# Generate the reverse (PTR) zone file for a given subnet
generate_reverse_zone() {
    local rev_zone="$1"
    local base_ip="$2"  # e.g. 192.168.1
    local rev_file="$ZONES_DIR/db.rev.$base_ip"

    cat > "$rev_file" << EOF
; Reverse Zone for $base_ip.0/24
; Generated by bind9_setup.sh on $(date)

\$TTL    86400

@       IN      SOA     ns1.$(echo "$base_ip" | awk -F. '{print $1"."$2"."$3}' | awk '{print NR}')  admin. (
                        $SERIAL     ; Serial
                        3600        ; Refresh
                        1800        ; Retry
                        604800      ; Expire
                        86400       ; Minimum TTL
                        )

@       IN      NS      ns1.

EOF

    # Add a PTR record for every domain whose IP falls in this subnet
    for i in "${!DOMAINS[@]}"; do
        local dip="${DOMAIN_IPS[$i]}"
        local dip_base="${dip%.*}"
        if [[ "$dip_base" == "$base_ip" ]]; then
            local last_octet="${dip##*.}"
            local domain="${DOMAINS[$i]}"
            echo "$last_octet    IN      PTR     ${domain}." >> "$rev_file"
            print_info "  PTR: $dip → $domain"
        fi
    done

    chown bind:bind "$rev_file"
    chmod 644 "$rev_file"
    print_success "Reverse zone created: $rev_file"
}

# Orchestrate creation of all forward and reverse zone files
generate_all_zones() {
    print_step "Step 5: Generating Zone Files"

    # Generate a zone file for each domain
    for i in "${!DOMAINS[@]}"; do
        local domain="${DOMAINS[$i]}"
        local ip="${DOMAIN_IPS[$i]}"
        echo ""
        echo -e "  ${CYAN}▸ Creating zone for: $domain${NC}"
        generate_zone_file "$domain" "$ip"
    done

    echo ""
    echo -e "  ${CYAN}▸ Creating Reverse Zones...${NC}"

    # Generate reverse zones, skipping duplicates
    declare -A PROCESSED_REV
    for rz_entry in "${REVERSE_ZONES[@]}"; do
        local rev_zone="${rz_entry%%|*}"
        local rev_ip="${rz_entry##*|}"
        local base_ip="${rev_ip%.*}"

        if [[ -z "${PROCESSED_REV[$base_ip]+x}" ]]; then
            PROCESSED_REV["$base_ip"]=1
            echo ""
            echo -e "  ${CYAN}▸ Reverse Zone: $rev_zone${NC}"
            generate_reverse_zone "$rev_zone" "$base_ip"
        fi
    done
}

# Write the top-level named.conf that includes options, local zones, and logging
generate_named_conf() {
    print_info "Updating main named.conf..."

    cat > "$NAMED_CONF" << EOF
// named.conf - Main BIND9 configuration
// Generated by bind9_setup.sh on $(date)

include "$NAMED_OPTIONS";
include "$NAMED_LOCAL";

// Logging configuration
logging {
        channel default_log {
                file "/var/log/named/default" versions 3 size 20m;
                print-time yes;
                print-severity yes;
                print-category yes;
        };
        channel queries_log {
                file "/var/log/named/queries" versions 3 size 20m;
                print-time yes;
        };
        channel security_log {
                file "/var/log/named/security" versions 3 size 20m;
                print-time yes;
                print-severity yes;
        };
        category default  { default_log; };
        category queries  { queries_log; };
        category security { security_log; };
};
EOF

    # Create the named log directory with proper permissions
    mkdir -p /var/log/named
    chown bind:bind /var/log/named
    chmod 755 /var/log/named

    print_success "Updated: $NAMED_CONF"
}

# ─── Service Management ───────────────────────────────────────
configure_service() {
    print_step "Step 6: Starting and Enabling the Service"

    # Enable named to start automatically on boot
    systemctl enable named >> "$LOG_FILE" 2>&1
    print_success "BIND9 enabled to start on boot."

    # Restart the service to apply the new configuration
    print_info "Restarting BIND9..."
    systemctl restart named >> "$LOG_FILE" 2>&1
    sleep 2

    if systemctl is-active --quiet named; then
        print_success "BIND9 is running successfully! ✓"
    else
        print_error "BIND9 failed to start."
        echo ""
        print_info "Checking journal for errors..."
        journalctl -u named --no-pager -n 20
        exit 1
    fi
}

# ─── Firewall Configuration ───────────────────────────────────
configure_firewall() {
    print_step "Step 7: Firewall Configuration"

    if command -v ufw &>/dev/null; then
        local ufw_status
        ufw_status=$(ufw status | head -1)
        print_info "UFW status: $ufw_status"

        if confirm "Add UFW rules to allow DNS traffic (port 53)?"; then
            ufw allow 53/tcp >> "$LOG_FILE" 2>&1
            ufw allow 53/udp >> "$LOG_FILE" 2>&1
            print_success "Port 53 opened (TCP/UDP)."

            if confirm "Enable UFW now if it is not already active?" "n"; then
                ufw --force enable >> "$LOG_FILE" 2>&1
                print_success "UFW enabled."
            fi
        fi
    else
        print_warning "UFW is not installed. Make sure port 53 is open manually."
    fi
}

# ─── Testing & Verification ───────────────────────────────────
run_tests() {
    print_step "Step 8: Testing and Verifying the Setup"

    echo ""
    echo -e "  ${WHITE}${BOLD}═══ Test Results ═══${NC}"
    echo ""

    # Test 1: Validate the global named.conf syntax
    echo -e "  ${CYAN}▸ Test 1: Global configuration syntax check${NC}"
    if named-checkconf 2>/dev/null; then
        print_success "named-checkconf: configuration is valid ✓"
    else
        print_error "named-checkconf: errors found in configuration"
        named-checkconf 2>&1 | while read -r line; do
            echo -e "    ${RED}$line${NC}"
        done
    fi

    echo ""

    # Test 2: Validate each zone file individually
    echo -e "  ${CYAN}▸ Test 2: Zone file syntax check${NC}"
    for domain in "${DOMAINS[@]}"; do
        local zone_file="$ZONES_DIR/db.$domain"
        if named-checkzone "$domain" "$zone_file" >> "$LOG_FILE" 2>&1; then
            print_success "Zone $domain: valid ✓"
        else
            print_error "Zone $domain: errors found"
            named-checkzone "$domain" "$zone_file" 2>&1 | while read -r line; do
                echo -e "    ${RED}$line${NC}"
            done
        fi
    done

    echo ""

    # Test 3: Confirm the named service is active
    echo -e "  ${CYAN}▸ Test 3: Service status${NC}"
    local service_status
    service_status=$(systemctl is-active named)
    if [[ "$service_status" == "active" ]]; then
        print_success "named service: running ✓"
    else
        print_error "named service: $service_status"
    fi

    echo ""

    # Test 4: Resolve each configured domain via dig
    echo -e "  ${CYAN}▸ Test 4: DNS resolution tests${NC}"
    sleep 1

    for i in "${!DOMAINS[@]}"; do
        local domain="${DOMAINS[$i]}"
        local expected_ip="${DOMAIN_IPS[$i]}"

        echo ""
        echo -e "  ${WHITE}  Domain: $domain${NC}"

        # Check the A record
        local resolved_ip
        resolved_ip=$(dig @127.0.0.1 "$domain" A +short 2>/dev/null | head -1)

        if [[ "$resolved_ip" == "$expected_ip" ]]; then
            print_success "  A Record: $domain → $resolved_ip ✓"
        elif [[ -n "$resolved_ip" ]]; then
            print_warning "  A Record: $domain → $resolved_ip (expected: $expected_ip)"
        else
            print_error "  A Record: could not resolve $domain"
        fi

        # Check www subdomain resolution
        local www_ip
        www_ip=$(dig @127.0.0.1 "www.$domain" A +short 2>/dev/null | head -1)
        if [[ -n "$www_ip" ]]; then
            print_success "  www.$domain → $www_ip ✓"
        else
            print_error "  www.$domain: resolution failed"
        fi

        # Check MX record
        local mx_record
        mx_record=$(dig @127.0.0.1 "$domain" MX +short 2>/dev/null | head -1)
        if [[ -n "$mx_record" ]]; then
            print_success "  MX Record: $mx_record ✓"
        else
            print_warning "  MX Record: not resolved"
        fi

        # Check PTR (reverse) record
        local ptr_record
        ptr_record=$(dig @127.0.0.1 -x "$expected_ip" +short 2>/dev/null | head -1)
        if [[ -n "$ptr_record" ]]; then
            print_success "  PTR Record: $expected_ip → $ptr_record ✓"
        else
            print_warning "  PTR Record: not resolved (may be normal)"
        fi
    done

    echo ""

    # Test 5: Verify external resolution works through the forwarders
    echo -e "  ${CYAN}▸ Test 5: External resolution via forwarders${NC}"
    local ext_result
    ext_result=$(dig @127.0.0.1 google.com A +short 2>/dev/null | head -1)
    if [[ -n "$ext_result" ]]; then
        print_success "External resolution: google.com → $ext_result ✓"
    else
        print_warning "External resolution failed (possible network issue)."
    fi
}

# ─── Summary ─────────────────────────────────────────────────
print_summary() {
    print_step "✅ Setup Summary"

    echo ""
    echo -e "${GREEN}╔══════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║          BIND9 DNS Server configured successfully! 🎉        ║${NC}"
    echo -e "${GREEN}╚══════════════════════════════════════════════════════════════╝${NC}"
    echo ""

    echo -e "  ${WHITE}${BOLD}Server Information:${NC}"
    echo -e "    ${CYAN}Server IP:     ${NC} $SERVER_IP"
    echo -e "    ${CYAN}BIND9 Version: ${NC} $(named -v 2>&1 | head -1)"
    echo -e "    ${CYAN}Forwarders:    ${NC} ${DNS_FORWARDERS[*]}"
    echo ""

    echo -e "  ${WHITE}${BOLD}Configured Domains (${#DOMAINS[@]}):${NC}"
    for i in "${!DOMAINS[@]}"; do
        echo -e "    ${GREEN}✔${NC}  ${BOLD}${DOMAINS[$i]}${NC}"
        echo -e "       ${CYAN}IP:  ${NC} ${DOMAIN_IPS[$i]}"
        echo -e "       ${CYAN}Type:${NC} ${DOMAIN_TYPES[$i]}"
        echo -e "       ${CYAN}File:${NC} $ZONES_DIR/db.${DOMAINS[$i]}"
    done
    echo ""

    echo -e "  ${WHITE}${BOLD}Configuration Files:${NC}"
    echo -e "    ${CYAN}$NAMED_CONF${NC}"
    echo -e "    ${CYAN}$NAMED_OPTIONS${NC}"
    echo -e "    ${CYAN}$NAMED_LOCAL${NC}"
    echo -e "    ${CYAN}$ZONES_DIR/${NC}"
    echo ""

    echo -e "  ${WHITE}${BOLD}Useful Commands:${NC}"
    echo -e "    ${YELLOW}systemctl status named${NC}           # Service status"
    echo -e "    ${YELLOW}systemctl restart named${NC}          # Restart service"
    echo -e "    ${YELLOW}named-checkconf${NC}                  # Validate config"
    echo -e "    ${YELLOW}named-checkzone <domain> <file>${NC}  # Validate zone"
    echo -e "    ${YELLOW}dig @$SERVER_IP <domain>${NC}         # Test DNS lookup"
    echo -e "    ${YELLOW}dig @$SERVER_IP -x <IP>${NC}          # Reverse lookup"
    echo -e "    ${YELLOW}journalctl -u named -f${NC}           # Follow live logs"
    echo ""

    echo -e "  ${WHITE}${BOLD}To use this DNS server on another machine:${NC}"
    echo -e "    Edit ${CYAN}/etc/resolv.conf${NC} and add:"
    echo -e "    ${YELLOW}nameserver $SERVER_IP${NC}"
    echo ""

    echo -e "  ${DIM}📋 Full log: $LOG_FILE${NC}"
    echo ""
}

# ─── Management Menu ─────────────────────────────────────────
management_menu() {
    while true; do
        echo ""
        echo -e "${BOLD}${BLUE}┌─────────────────────────────────────────┐${NC}"
        echo -e "${BOLD}${BLUE}│         BIND9 DNS Management Menu        │${NC}"
        echo -e "${BOLD}${BLUE}└─────────────────────────────────────────┘${NC}"
        echo ""
        echo -e "  ${CYAN}1)${NC} Add a new domain"
        echo -e "  ${CYAN}2)${NC} List configured domains"
        echo -e "  ${CYAN}3)${NC} Test DNS resolution for a domain"
        echo -e "  ${CYAN}4)${NC} Restart BIND9"
        echo -e "  ${CYAN}5)${NC} Show service status"
        echo -e "  ${CYAN}6)${NC} View logs"
        echo -e "  ${CYAN}7)${NC} Validate configuration"
        echo -e "  ${CYAN}0)${NC} Exit"
        echo ""
        prompt "Select an option"
        read -r choice

        case "$choice" in
            1)
                # Add a new domain zone interactively
                echo ""
                local new_domain new_ip
                prompt "New domain name"
                read -r new_domain
                if ! validate_domain "$new_domain"; then
                    print_error "Invalid domain name."
                    continue
                fi
                prompt "Domain IP (press Enter for $SERVER_IP)"
                read -r new_ip
                new_ip="${new_ip:-$SERVER_IP}"
                if ! validate_ip "$new_ip"; then
                    print_error "Invalid IP address."
                    continue
                fi

                # Write the zone file for the new domain
                generate_zone_file "$new_domain" "$new_ip"

                # Append the zone declaration to named.conf.local
                cat >> "$NAMED_LOCAL" << EOF

zone "$new_domain" {
        type master;
        file "$ZONES_DIR/db.$new_domain";
        allow-update { none; };
};
EOF
                # Reload BIND9 to pick up the new zone without full restart
                systemctl reload named >> "$LOG_FILE" 2>&1
                print_success "Domain added: $new_domain"
                ;;

            2)
                # List all zones declared in named.conf.local
                echo ""
                print_info "Zones in named.conf.local:"
                grep "^zone" "$NAMED_LOCAL" | while read -r line; do
                    echo -e "  ${CYAN}•${NC} $line"
                done
                ;;

            3)
                # Run a quick dig query for all common record types
                echo ""
                prompt "Domain to test"
                read -r test_domain
                echo ""
                echo -e "  ${WHITE}DNS query results for: $test_domain${NC}"
                echo -e "  ${CYAN}A Record: ${NC} $(dig @127.0.0.1 "$test_domain" A   +short 2>/dev/null)"
                echo -e "  ${CYAN}MX Record:${NC} $(dig @127.0.0.1 "$test_domain" MX  +short 2>/dev/null)"
                echo -e "  ${CYAN}NS Record:${NC} $(dig @127.0.0.1 "$test_domain" NS  +short 2>/dev/null)"
                echo -e "  ${CYAN}TXT Record:${NC}$(dig @127.0.0.1 "$test_domain" TXT +short 2>/dev/null)"
                ;;

            4)
                systemctl restart named
                print_success "BIND9 restarted."
                ;;

            5)
                echo ""
                systemctl status named --no-pager
                ;;

            6)
                echo ""
                journalctl -u named --no-pager -n 30
                ;;

            7)
                echo ""
                named-checkconf \
                    && print_success "Configuration is valid." \
                    || print_error "Errors found in configuration."
                ;;

            0)
                echo ""
                print_success "Thank you for using the BIND9 Setup Script!"
                exit 0
                ;;

            *)
                print_error "Invalid option. Please try again."
                ;;
        esac

        press_enter
    done
}

# ─── Main Entry Point ─────────────────────────────────────────
main() {
    # Initialize the log file, fall back to /tmp if /var/log is not writable
    touch "$LOG_FILE" 2>/dev/null || LOG_FILE="/tmp/bind9_setup.log"
    log "=== BIND9 setup started ==="

    print_banner

    # Pre-flight checks
    check_root
    check_ubuntu

    # Summarize what the script will do
    echo -e "  ${WHITE}This script will:${NC}"
    echo -e "  ${GREEN}✔${NC}  Install BIND9 and helper tools"
    echo -e "  ${GREEN}✔${NC}  Configure named.conf and related files"
    echo -e "  ${GREEN}✔${NC}  Create zone files for each domain"
    echo -e "  ${GREEN}✔${NC}  Set up reverse DNS zones"
    echo -e "  ${GREEN}✔${NC}  Start and enable the service"
    echo -e "  ${GREEN}✔${NC}  Run a full post-setup test"
    echo ""

    if ! confirm "Ready to begin?"; then
        echo ""
        print_info "Aborted."
        exit 0
    fi

    # Execute each installation step in order
    install_bind9
    press_enter

    configure_server_settings
    press_enter

    add_domains_interactive
    press_enter

    add_extra_records
    press_enter

    # Generate all BIND9 configuration and zone files
    print_step "Generating Configuration Files"
    generate_named_conf_options
    generate_named_conf_local
    generate_named_conf
    generate_all_zones
    print_success "All configuration files generated."

    press_enter

    configure_service
    configure_firewall
    press_enter

    run_tests
    press_enter

    print_summary

    # Optionally launch the interactive management menu
    if confirm "Open the interactive management menu?"; then
        management_menu
    fi
}

# ─── Run ─────────────────────────────────────────────────────
main "$@"
