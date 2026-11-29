# Forside-billeder: the images in the Forside slider. Only admins can see and change them (the sidebar link is admin only too).
class SlidesController < ApplicationController
  before_action :require_admin
  before_action :set_slide, only: %i[ edit update destroy ]

  def index
    @slides = Slide.ordered.with_attached_image
  end

  def new
    # The next free place, so a new image goes after the others.
    @slide = Slide.new(position: ((1..Slide::MAX).to_a - Slide.pluck(:position)).first || Slide::MAX)
  end

  def create
    @slide = Slide.new(slide_params)

    if @slide.save
      redirect_to slides_path, notice: "Billedet \"#{@slide.title}\" er lagt på forsiden."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @slide.update(slide_params)
      redirect_to slides_path, notice: "Billedet \"#{@slide.title}\" er gemt."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @slide.destroy!
    redirect_to slides_path, notice: "Billedet \"#{@slide.title}\" er slettet."
  end

  private
    def set_slide
      @slide = Slide.find(params[:id])
    end

    def slide_params
      params.expect(slide: [ :title, :text, :position, :image ])
    end
end
