variable "subscription_id" {
  description = "Subscription of the Foundry account (used to build the import IDs)."
  type        = string
  default     = "9260b4e3-6943-43d4-b7f4-15fbe7337d21"
}

variable "resource_group_name" {
  description = "Resource group of the Foundry account (shared with the lakehouse)."
  type        = string
  default     = "rg-herbalife-dev-core"
}

variable "location" {
  description = "Region of the Foundry account and project."
  type        = string
  default     = "eastus2"
}

variable "account_name" {
  description = "Foundry (AIServices) account name; also its custom subdomain."
  type        = string
  default     = "jetops-foundry-dev-9260b4e3"
}

variable "project_name" {
  description = "Foundry project that hosts the agent and connections."
  type        = string
  default     = "fleet-maintenance-copilot"
}

variable "chat_deployment_capacity" {
  description = "gpt-4-1-mini capacity in thousands of tokens per minute."
  type        = number
  default     = 50
}

variable "embedding_deployment_capacity" {
  description = "text-embedding-3-small capacity in thousands of tokens per minute."
  type        = number
  default     = 50
}

variable "ci_principal_object_id" {
  description = "Object ID of the GitHub Actions service principal (sp-jetops-github). Pinned so a run by a person doesn't retarget the role assignments."
  type        = string
  default     = "14e5ff97-748e-4edf-a49a-cfb1c6323fb2"
}

variable "log_analytics_workspace_name" {
  description = "Log Analytics workspace (from lakehouse/) that receives Foundry audit and request logs."
  type        = string
  default     = "law-herbalife-dev"
}

# --- AI security -----------------------------------------------------------

variable "content_filter_block" {
  description = "true = Prompt Shields and content filters block what they detect. false = annotate only (detections are logged but the request goes through) - useful when red-teaming to see what an attack would have done."
  type        = bool
  default     = true
}

variable "content_filter_severity" {
  description = "Lowest severity that the hate/sexual/violence/self-harm filters act on: Low (strictest), Medium or High."
  type        = string
  default     = "Medium"

  validation {
    condition     = contains(["Low", "Medium", "High"], var.content_filter_severity)
    error_message = "content_filter_severity must be Low, Medium or High."
  }
}

variable "enable_defender_for_ai" {
  description = "Turn on Microsoft Defender for AI services for the subscription (threat alerts for jailbreaks, data leakage, credential theft, etc.). Billed per 1K tokens scanned, so ~$0 while idle."
  type        = bool
  default     = true
}
