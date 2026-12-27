class Ability
  include CanCan::Ability

  def initialize(user)
    user ||= User.new # guest user (not logged in)
    if user.has_role? :admin
      can :manage, :all
    else
      can :read, :all

      can [:claim, :claim_process], Location do |l|
        user.persisted?
      end

      can :manage, ClassifiedListing, user_id: user.id

      can :manage, BusinessImprovementArea, user_id: user.id

      can :manage, Location do |location|
        location.user_can_manage?(user)
      end

      can :manage, Manager, location: { id: user.location_ids }

      can :manage, LocationImage do |location_image|
        can? :manage, location_image.location
      end

      can :manage, BlogEntry do |blog|
        can? :manage, blog.bloggable
      end

      can :manage, NewsArticle do |article|
        can? :manage, article.newsable
      end

      can :manage, MediaAttachment do |media_attachment|
        can? :manage, media_attachment.attachable
      end

      can :manage, StatusUpdate do |status_update|
        can? :manage, status_update.statusable
      end

      can :manage, NewHomeCommunity do |new_home_community|
        can? :manage, new_home_community.location
      end

      can :manage, NewHome do |new_home|
        can? :manage, new_home.new_home_community
      end

      can :manage, AutomotiveListing do |automotive_listing|
        can? :manage, automotive_listing.location
      end

      can :manage, Product do |product|
        can? :manage, product.location
      end

      can :manage, Coupon do |coupon|
        can? :manage, coupon.location
      end

      can :manage, Service do |service|
        can? :manage, service.location
      end

      can :manage, Event do |event|
        can? :manage, event.location
      end

      can :manage, EmploymentListing do |employment_listing|
        can? :manage, employment_listing.location
      end

      cannot :read, SocialProfile do |social_profile|
        cannot? :manage, social_profile.owner
      end

      can :manage, SocialProfile do |social_profile|
        can? :manage, social_profile.owner
      end

      # A private profile is only for its owner (its managers) and admins, and so are its posts.
      cannot [:read, :claim, :claim_process], Location do |location|
        location.private_profile? && !location.user_owns?(user)
      end

      { StatusUpdate => :statusable, BlogEntry => :bloggable, NewsArticle => :newsable, MediaAttachment => :attachable,
        Event => :location, Product => :location, Service => :location, Coupon => :location,
        RealEstateListing => :location, EmploymentListing => :location, AutomotiveListing => :location,
        RentalProperty => :location, NewHomeCommunity => :location }.each do |model, owner|
        cannot :read, model do |post|
          cannot? :read, post.public_send(owner)
        end
      end

      # An account's page shows its email and phone number, and its newsfeed shows who it follows, so both are only for
      # the person themselves. What members may see of each other is the personal profile (/citizen/<slug>).
      cannot :read, User
      can [:show, :favorites, :update_profile], User, id: user.id

      # An order is for its buyer, and for the managers of the business that sells it, who can also change its status.
      cannot :read, Order
      can :show, Order, customer_id: user.id
      can :manage, Order do |order|
        can? :manage, order.seller
      end
    end
  end
end
