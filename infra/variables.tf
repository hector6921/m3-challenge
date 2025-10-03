variable "project_id" { 
    type = string
    }
variable "region"     { 
    type = string  
    default = "us-central1"
    }
variable "zone"       { 
    type = string  
    default = "us-central1-a"
    }
variable "redis_mode" { 
    type = string  
    default = "vm"
    } # vm or memorystore
variable "api_image"  { 
    type = string  
    default = null
    }

variable "gpu_shared_token" { 
    type = string  
    sensitive = true
    }
