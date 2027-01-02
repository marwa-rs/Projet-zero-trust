# Démonstration : un groupe de sécurité qui ouvre SSH à tout Internet
resource "aws_security_group" "ssh_ouvert" {
  name        = "demo-ssh-ouvert"
  description = "Demo Checkov, ne pas fusionner"

  ingress {
    description = "SSH depuis Internet"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
