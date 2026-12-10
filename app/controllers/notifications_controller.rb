class NotificationsController < ApplicationController
  def index
    @notifications = Current.user.notifications
                                 .includes(application: [ :user, { recruitment: :user } ])
                                 .recent
  end
end
