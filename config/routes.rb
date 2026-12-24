Rails.application.routes.draw do
  devise_for :users,
    controllers: {
      omniauth_callbacks: "users/omniauth_callbacks"
    }

  root "sessions#login"

  get "/home", to: "home#index", as: :home
  get "/exam_notes", to: "home#exam_notes", as: :exam_notes

  get "/login", to: "sessions#login"
  get "/mobile_auth/csrf", to: "mobile_auth#csrf"
  get  "/mobile_auth/google",        to: "mobile_auth#google",        as: :mobile_auth_google
  post "/mobile_auth/google_native", to: "mobile_auth#google_native", as: :mobile_auth_google_native
  get  "/mobile_auth/apple",         to: "mobile_auth#apple",         as: :mobile_auth_apple
  get  "/mobile_auth/apple_nonce",   to: "mobile_auth#apple_nonce",   as: :mobile_auth_apple_nonce
  post "/mobile_auth/apple_native",  to: "mobile_auth#apple_native",  as: :mobile_auth_apple_native
  get  "/mobile_auth/complete",      to: "mobile_auth#complete",      as: :mobile_auth_complete
  post "/guest_login", to: "sessions#guest_login"
  delete "/logout", to: "sessions#destroy"

  get "/questions", to: "questions#index"
  get "/questions/review", to: "questions#review"
  get "/subcategories", to: "questions#subcategories", as: :subcategories
  get "/anatomy_subcategories", to: "questions#subcategories", as: :anatomy_subcategories
  get "/select", to: "questions#select"
  post "/questions/api_create", to: "questions#api_create"
  post "/questions/answered", to: "questions#answered"

  get "illustrations", to: "home#illustrations"
  get "/category", to: "home#category"
  get "/bone_pdfs", to: "home#bone_pdfs"
  get "/muscle_pdfs", to: "home#muscle_pdfs"
  get "/physiology_pdfs", to: "home#physiology_pdfs"
  get "/anatomy_pdfs", to: "home#anatomy_pdfs"
  get "/neurovascular_pdfs", to: "home#neurovascular_pdfs"
  get "/kinesiology_pdfs", to: "home#kinesiology_pdfs"
  get "/sample_pdfs/:kind/pages/:page", to: "home#sample_pdf_page", as: :sample_pdf_page,
    constraints: { kind: /bone|muscle|vessel_nerve|physiology|kinesiology/, page: /\d+/ }
  get "/sample_pdfs/:kind", to: "home#sample_pdf", as: :sample_pdf,
    constraints: { kind: /bone|muscle|vessel_nerve|physiology|kinesiology/ }
  get "/physiology", to: "home#physiology"
  get "/materials", to: "questions#materials"
  get "/stamps", to: "home#stamps"
  get "/daily_records", to: "home#daily_records", as: :daily_records
  get "/study_snapshot", to: "home#study_snapshot"
  post "/questions/review_time", to: "questions#review_time"

  get "/contact", to: "home#contact", as: :contact
  post "/contact", to: "home#submit_contact", as: :submit_contact

  get "/illustration_count", to: "questions#illustration_count"

  get "anatomy_analysis", to: "home#anatomy_analysis"
  get "physiology_analysis", to: "home#physiology_analysis"
  get "kinesiology_analysis", to: "home#kinesiology_analysis"
  get "event_stamps", to: "home#event_stamps"

  get "/about", to: "home#about"
  get "/terms", to: "home#terms"
  get "/privacy", to: "home#privacy"
  get "/account_delete", to: "home#account_delete", as: :account_delete
  delete "/account_delete", to: "home#destroy_account", as: :destroy_account

  get "/tutorial", to: "home#tutorial"

  get "export/anatomy_choice", to: "export#anatomy_choice"
  get "export/anatomy_true_false", to: "export#anatomy_true_false"
  get "export/physiology_choice", to: "export#physiology_choice"
  get "export/physiology_true_false", to: "export#physiology_true_false"
  get "export/kinesiology_choice", to: "export#kinesiology_choice"
  get "export/kinesiology_true_false", to: "export#kinesiology_true_false"
end
