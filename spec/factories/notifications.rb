FactoryBot.define do
  factory :notification do
    association :application
    recipient { application.user }
    action { "approved" }

    trait :applied do
      recipient { application.recruitment.user }
      action { "applied" }
    end

    trait :rejected do
      recipient { application.user }
      action { "rejected" }
    end
  end
end
