class HomeController < ApplicationController
  include AccountDeletion
  CONTACT_MESSAGE_MAX_LENGTH = 2000
  CONTACT_COOLDOWN_SECONDS = 30
  SAMPLE_PAGE_COUNTS = {
    "bone" => 3,
    "muscle" => 3,
    "vessel_nerve" => 3,
    "physiology" => 3,
    "kinesiology" => 3
  }.freeze

  # ログイン前でも利用規約・プライバシーポリシーを表示できるようにする
  skip_before_action :authenticate_user!, only: [:terms, :privacy], raise: false
  skip_before_action :require_login, only: [:terms, :privacy, :sample_pdf, :sample_pdf_page], raise: false

  before_action :require_registered_user, only: [
    :anatomy_analysis,
    :physiology_analysis,
    :kinesiology_analysis,

    :stamps,
    :daily_records,
    :study_snapshot,
    :event_stamps,

    :contact,
    :submit_contact,
    :about,
    :account_delete,
    :destroy_account
  ]

  def index
    if session.delete(:show_tutorial)
      redirect_to tutorial_path and return
    end

    @show_stamp_reward = session.delete(:show_stamp_reward)
  end

  def illustrations
  end

  # Navigation only until the sample and paid notes are ready.
  def exam_notes
    @profession = params[:profession].to_s
    @exam_number = params[:exam].to_s
    return head :not_found unless ["", "pt", "ot"].include?(@profession)
    return head :not_found unless ["", "60"].include?(@exam_number)
    return head :not_found if @profession.empty? && !@exam_number.empty?

    @profession_label = { "pt" => "PT（理学療法士）", "ot" => "OT（作業療法士）" }[@profession]
  end

  def category
    @category = params[:name]

    category_map = {
      "解剖学" => "解剖",
      "生理学" => "生理",
      "運動学" => "運動"
    }

    @question_count = Question.where(
      category: category_map[@category]
    ).count
  end

  def bone
  end

  def muscle
  end

  def anatomy_analysis
  end

  def physiology_analysis
  end

  def kinesiology_analysis
  end

  def anatomy_pdfs
  end

  def bone_pdfs
    @pdf_product = PdfProduct.find_by(title: "骨資料集")
  end

  def muscle_pdfs
    @pdf_product = PdfProduct.find_by(title: "筋肉資料集")
  end

  def neurovascular_pdfs
    @pdf_product = PdfProduct.find_by(title: "神経・血管資料集")
  end

  def physiology_pdfs
    @pdf_product = PdfProduct.find_by(title: "生理学資料集")
  end

  def kinesiology_pdfs
    @pdf_product = PdfProduct.find_by(title: "運動学資料集")
  end

  def sample_pdf
    @sample_kind = sample_pdf_kind
    return head :not_found unless @sample_kind

    @page_count = 3
  end

  def sample_pdf_page
    sample_kind = sample_pdf_kind
    return head :not_found unless sample_kind

    page = params[:page].to_i
    return head :not_found unless page.between?(1, 3)

    image_path = Rails.root.join("public", "pdfs", sample_kind, "sample_page_#{page}.jpg")
    return head :not_found unless image_path.file?

    send_file image_path.to_s,
      type: "image/jpeg",
      disposition: "inline",
      filename: image_path.basename.to_s
  end

  def sample_pdf_kind
    kind = params[:kind].to_s.strip
    SAMPLE_PAGE_COUNTS.key?(kind) ? kind : nil
  end

  def study_snapshot
    response.headers["Cache-Control"] = "private, no-store"
    render json: StudySummary.snapshot(current_user)
  end

  def daily_records
    response.headers["Cache-Control"] = "no-store"
    @today = DailyStudyRecord.today
    month = params[:month].to_s
    @month = month.match?(/\A\d{4}-\d{2}\z/) ? Date.strptime(month, "%Y-%m") : @today.beginning_of_month
    return head :bad_request unless @month.year.between?(2000, 2100)
    @records = current_user.daily_study_records.includes(:stamp)
                           .where(studied_on: @month.all_month).index_by(&:studied_on)
    dates = current_user.daily_study_records.pluck(:studied_on).to_set
    @total_days = dates.size
    @summary = StudySummary.new(@records.values)
    @streak = StudySummary.streak(dates, @today)
  rescue Date::Error
    head :bad_request
  end

  def stamps
    @owned_stamp_ids = current_user.user_stamps.pluck(:stamp_id)
  end

  def contact
    @message = ""
  end

  def submit_contact
    @message = contact_message

    if @message.blank?
      flash.now[:alert] = "お問い合わせ内容を入力してください。"
      render :contact, status: :unprocessable_entity
      return
    end

    if @message.length > CONTACT_MESSAGE_MAX_LENGTH
      flash.now[:alert] = "お問い合わせ内容は2000文字以内で入力してください。"
      render :contact, status: :unprocessable_entity
      return
    end

    if contact_cooldown_active?
      flash.now[:alert] = "連続送信を防ぐため、少し待ってからもう一度お試しください。"
      render :contact, status: :too_many_requests
      return
    end

    ContactMailer.with(
      user: current_user,
      message: @message
    ).contact_email.deliver_now

    session[:contact_last_sent_at] = Time.current.to_i

    redirect_to contact_path,
      notice: "お問い合わせを送信しました。ありがとうございます！"

  rescue StandardError => error
    Rails.logger.error(
      "[ContactMailer] お問い合わせ送信失敗: #{error.class}: #{error.message}"
    )

    flash.now[:alert] =
      "送信に失敗しました。時間をおいて、もう一度お試しください。"

    render :contact, status: :service_unavailable
  end

  def event_stamps
    @owned_stamp_ids = current_user.user_stamps.pluck(:stamp_id)
  end

  def about
  end

  def terms
  end

  def privacy
  end

  def account_delete
    response.headers["Cache-Control"] = "no-store"
    session.delete(:apple_deletion_intent)
  end

  def destroy_account
    unless params[:confirm_deletion] == "1"
      redirect_to account_delete_path, alert: "削除内容を確認してチェックを入れてください。", status: :see_other
      return
    end

    if current_user.provider == "apple"
      if params[:apple_id_token].present?
        nonce = session.delete(:apple_native_nonce).to_s
        payload = AppleIdentityTokenVerifier.new(
          id_token: params[:apple_id_token],
          audiences: ["com.bonebuddystudio.physioapp", "com.bonebuddystudio.ptot", ENV["APPLE_NATIVE_CLIENT_ID"]]
        ).verify!
        actual_nonce = payload["nonce"].to_s
        unless nonce.present? && nonce.bytesize == actual_nonce.bytesize &&
               ActiveSupport::SecurityUtils.secure_compare(nonce, actual_nonce) &&
               payload["sub"] == current_user.uid
          raise AppleTokenRevoker::Error, "Apple account confirmation failed"
        end
        AppleTokenRevoker.new(client_id: payload.fetch("aud")).revoke_code!(
          code: params[:apple_authorization_code], uid: current_user.uid
        )
      else
        session[:apple_deletion_intent] = { "user_id" => current_user.id, "expires_at" => 10.minutes.from_now.to_i }
        response.headers["Cache-Control"] = "no-store"
        render "home/apple_deletion_auth"
        return
      end
    end

    finish_account_deletion!
  rescue AppleTokenRevoker::Error, AppleIdentityTokenVerifier::VerificationError, ActiveRecord::RecordNotDestroyed, ActiveRecord::InvalidForeignKey => error
    account_deletion_failed(error)
  end

  def tutorial
    @page = (params[:page] || 1).to_i
    @page = 1 if @page < 1
    @page = 5 if @page > 5
  end

  private

  def contact_message
    params.dig(:contact, :message).to_s.strip
  end

  def contact_cooldown_active?
    last_sent_at = session[:contact_last_sent_at].to_i
    return false if last_sent_at.zero?

    (Time.current.to_i - last_sent_at) < CONTACT_COOLDOWN_SECONDS
  end
end
