import type { AppRole } from '@/domain/permissions'

export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[]

type ProfileRow = {
  id: string
  email: string
  full_name: string
  phone: string | null
  is_active: boolean
}

type RoleRow = {
  user_id: string
  role: AppRole
}

type TechnicianRow = {
  id: string
  user_id: string
  display_name: string
  is_active: boolean
}

type AuditRow = {
  id: string
  actor_id: string | null
  action: 'insert' | 'update' | 'delete'
  entity_type: string
  entity_id: string
  created_at: string
}

export type Database = {
  public: {
    Tables: {
      user_profiles: {
        Row: ProfileRow
        Insert: ProfileRow
        Update: Partial<ProfileRow>
        Relationships: []
      }
      user_roles: {
        Row: RoleRow
        Insert: RoleRow
        Update: Partial<RoleRow>
        Relationships: []
      }
      technicians: {
        Row: TechnicianRow
        Insert: TechnicianRow
        Update: Partial<TechnicianRow>
        Relationships: []
      }
      audit_logs: {
        Row: AuditRow
        Insert: AuditRow
        Update: Partial<AuditRow>
        Relationships: []
      }
    }
    Views: Record<string, never>
    Functions: {
      dashboard_summary: {
        Args: never
        Returns: Json
      }
      set_user_role: {
        Args: { target_user: string; new_role: AppRole }
        Returns: undefined
      }
      start_job: {
        Args: { target_job: string }
        Returns: string
      }
      complete_job: {
        Args: { target_job: string; completion_notes: string | null }
        Returns: string
      }
    }
    Enums: {
      app_role: AppRole
    }
    CompositeTypes: Record<string, never>
  }
}
