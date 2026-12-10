require "rails_helper"

RSpec.describe "Notifications", type: :request do
  def log_in(user, password: user.password)
    post session_path, params: { email_address: user.email_address, password: password }
  end

  let(:owner) { create(:user, name: "募集花子") }
  let(:applicant) { create(:user, name: "応募太郎") }
  let(:recruitment) { create(:recruitment, user: owner) }
  let(:application) { create(:application, recruitment:, user: applicant) }

  # 送信者は通知の種類によりapplication.userかrecruitment.userのどちらかしか使わない。
  # 1種類の通知だけのテストでは片方が「不要なeager loading」と判定されるため、このspecでのみ許可する
  around do |example|
    bullet_safelists = [
      { type: :unused_eager_loading, class_name: "Application", association: :user },
      { type: :unused_eager_loading, class_name: "Recruitment", association: :user }
    ]
    bullet_safelists.each { Bullet.add_safelist(it) }
    example.run
  ensure
    bullet_safelists.each { Bullet.delete_safelist(it) }
  end

  describe "GET /notifications" do
    context "未ログインの場合" do
      it "ログイン画面にリダイレクトされる" do
        get notifications_path
        expect(response).to redirect_to(new_session_path)
      end
    end

    context "募集者としてログインしている場合" do
      before { log_in(owner) }

      context "通知が0件の時" do
        it "専用の表示がされる" do
          get notifications_path
          expect(response).to have_http_status(:ok)
          expect(response.body).to include("通知はありません")
        end
      end

      context "応募(applied)通知があるとき" do
        before { application }

        it "送信者として応募者名と内容が表示される" do
          get notifications_path
          expect(response.body).to include("応募太郎")
          expect(response.body).to include(recruitment.title)
          expect(response.body).to include("に応募しました")
        end

        it "募集詳細ページへのリンクが表示される" do
          get notifications_path
          expect(response.body).to include(recruitment_path(recruitment))
        end

        it "通知が0件の表示はされない" do
          get notifications_path
          expect(response.body).not_to include("通知はありません")
        end
      end

      context "複数の通知があるとき" do
        let(:old_recruitment) { create(:recruitment, user: owner, title: "古い募集") }
        let(:new_recruitment) { create(:recruitment, user: owner, title: "新しい募集") }

        before do
          # old_recuruitmentを1日前に戻す
          travel_to(1.day.ago) { create(:application, recruitment: old_recruitment, user: applicant) }
          create(:application, recruitment: new_recruitment, user: applicant)
        end

        it "新着順で表示される" do
          get notifications_path
          expect(response.body.index("新しい募集")).to be < response.body.index("古い募集")
        end
      end

      context "他のユーザー宛ての通知があるとき" do
        let(:other_owner) { create(:user, name: "他人次郎") }
        let(:other_recruitment) { create(:recruitment, user: other_owner, title: "他人の募集") }

        before { create(:application, recruitment: other_recruitment, user: applicant) }

        it "他のユーザー宛ての通知は表示されない" do
          get notifications_path
          expect(response.body).not_to include("他人の募集")
          expect(response.body).to include("通知はありません")
        end
      end
    end

    context "応募者としてログインしている場合" do
      before { log_in(applicant) }

      context "承認(approved)通知があるとき" do
        before { application.approve }

        it "送信者として募集者名と内容が表示される" do
          get notifications_path
          expect(response.body).to include("募集花子")
          expect(response.body).to include(recruitment.title)
          expect(response.body).to include("承認されました")
        end
      end

      context "見送り(rejected)通知があるとき" do
        before { application.reject }

        it "送信者として募集者名と内容が表示される" do
          get notifications_path
          expect(response.body).to include("募集花子")
          expect(response.body).to include(recruitment.title)
          expect(response.body).to include("見送られました")
        end
      end

      context "自分が応募した際のapplied通知" do
        before { application }

        it "募集者宛てのため表示されない" do
          get notifications_path
          expect(response.body).not_to include("に応募しました")
        end
      end
    end
  end
end
