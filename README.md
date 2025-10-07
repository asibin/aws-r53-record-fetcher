# AWS Route 53 Record Fetcher

An interactive bash script for browsing and searching AWS Route 53 DNS records using a fuzzy finder interface.

## Features

- **Interactive Zone Selection**: Browse and select from your AWS Route 53 hosted zones using `fzf`
- **Record Search and Selection**: Search through DNS records with fuzzy matching
- **IP Address Lookup**: Find all DNS records pointing to a specific IP address across all hosted zones
- **Pipeable Output**: Clean output that can be piped to other commands for automation

## Prerequisites

Before running this script, ensure you have the following tools installed:

1. **AWS CLI** - for interacting with Route 53

   ```bash
   # Install via pip
   pip install awscli
   
   # Or via package manager (macOS)
   brew install awscli
   ```

2. **jq** - for JSON processing

   ```bash
   # macOS
   brew install jq
   
   # Ubuntu/Debian
   sudo apt-get install jq
   
   # CentOS/RHEL
   sudo yum install jq
   ```

3. **fzf** - for fuzzy finding interface

   ```bash
   # macOS
   brew install fzf
   
   # Ubuntu/Debian
   sudo apt-get install fzf
   
   # Or install via git
   git clone --depth 1 https://github.com/junegunn/fzf.git ~/.fzf
   ~/.fzf/install
   ```

4. **AWS Configuration** - Configure your AWS credentials

   ```bash
   aws configure
   ```

   Or ensure your environment has the necessary AWS credentials set up (IAM roles, environment variables, etc.).

## Permissions Required

The script requires the following AWS IAM permissions:

- `route53:ListHostedZones`
- `route53:ListResourceRecordSets`

## Usage

### Interactive Mode (Default)

```bash
./get_r53_records_fzf.sh [--format name|value]
```

1. Select a hosted zone from the fuzzy finder
2. Browse and search through DNS records
3. Select a record to output its name or value(s)

### IP Address Search Mode

```bash
./get_r53_records_fzf.sh --ip <ip-address>
```

Searches all hosted zones for records pointing to the specified IP address and outputs all matches.

Example:

```bash
./get_r53_records_fzf.sh --ip 192.168.1.100
```

### Output Format Options

Use `--format` to control the output format of the selected record:

- `--format name` (default): Outputs the DNS record name
- `--format value`: Outputs the record value(s) - IP addresses, CNAMEs, etc. (one per line, pipeable)

Examples:

```bash
# Default: output record name
./get_r53_records_fzf.sh

# Explicitly output record name
./get_r53_records_fzf.sh --format name

# Output record values (IPs, CNAMEs, etc.) for piping
./get_r53_records_fzf.sh --format value
```

## Output

- **Interactive mode (--format name)**: Outputs the selected DNS record name
- **Interactive mode (--format value)**: Outputs the value(s) of the selected record (IPs, CNAMEs, TXT records, etc.)
- **IP search mode**: Outputs all DNS record names pointing to the specified IP address

The script will exit with status code 1 if no records are found or if the user cancels the selection.

### Piping Examples

The clean output makes it easy to pipe results to other commands:

```bash
# Ping the selected domain
./get_r53_records_fzf.sh | xargs ping

# Ping the IP address directly
./get_r53_records_fzf.sh --format value | xargs -I {} ping -c 1 {}

# Copy the selected domain to clipboard (macOS)
./get_r53_records_fzf.sh | pbcopy

# Copy record value to clipboard (macOS)
./get_r53_records_fzf.sh --format value | pbcopy

# Copy to clipboard (Linux)
./get_r53_records_fzf.sh | xclip -selection clipboard

# Get SSL certificate info
./get_r53_records_fzf.sh | xargs -I {} openssl s_client -connect {}:443 -servername {}

# Resolve the selected domain to IP
./get_r53_records_fzf.sh | xargs dig +short

# Check HTTP status
./get_r53_records_fzf.sh | xargs -I {} curl -s -o /dev/null -w "%{http_code}" {}

# SSH to the IP address
./get_r53_records_fzf.sh --format value | xargs -I {} ssh user@{}

# Traceroute to the IP
./get_r53_records_fzf.sh --format value | xargs -I {} traceroute {}

```
